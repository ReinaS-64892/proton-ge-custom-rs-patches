#!/usr/bin/env bash
# Assemble the selected DXVK variant in a detached build checkout.
set -euo pipefail

patches=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(git -C "$patches" rev-parse --show-toplevel)
checkout=${RS_DXVK_BUILD_DIR:-"$root/dxvk"}
source_repo=${RS_DXVK_SOURCE:-https://github.com/ReinaS-64892/dxvk.git}
variant=$(<"$patches/rs-variant")

case "$variant" in
    dfr) branches=(dfr) ;;
    quad-subdivision) branches=(quad-subdivision) ;;
    rs-patches) branches=(dfr quad-subdivision) ;;
    *) printf 'Unknown DXVK variant: %s\n' "$variant" >&2; exit 1 ;;
esac

base=$(git -C "$root" rev-parse HEAD:dxvk)
if [[ $(git -C "$checkout" rev-parse --show-toplevel) != "$(realpath "$checkout")" ]] ||
   [[ $(git -C "$checkout" rev-parse HEAD) != "$base" ]] ||
   git -C "$checkout" symbolic-ref -q HEAD >/dev/null ||
   [[ -n $(git -C "$checkout" status --porcelain) ]]; then
    printf 'DXVK build checkout must be clean and detached at GE-Proton pin %s: %s\n' "$base" "$checkout" >&2
    exit 1
fi

export GIT_AUTHOR_NAME='RS Patches Build' GIT_AUTHOR_EMAIL='rs-patches-build@users.noreply.github.com'
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
export GIT_AUTHOR_DATE=$(git -C "$root" show -s --format=%cI HEAD)
export GIT_COMMITTER_DATE=$GIT_AUTHOR_DATE

for branch in "${branches[@]}"; do
    read -r pin old_pin old_base expected_tree < <(
        awk -v branch="$branch" '$1 == branch {print $2, $3, $4, $5}' "$patches/rs-refs"
    )
    [[ $pin =~ ^[0-9a-f]{40}$ ]] || { printf 'Invalid pin for %s\n' "$branch" >&2; exit 1; }
    git -C "$checkout" fetch --no-tags --no-recurse-submodules "$source_repo" "refs/heads/$branch"
    if ! git -C "$checkout" merge-base --is-ancestor "$pin" FETCH_HEAD; then
        # Recreate the rebased feature while the source remote still has the previous history.
        if [[ ! $old_pin =~ ^[0-9a-f]{40}$ || ! $old_base =~ ^[0-9a-f]{40}$ ||
              ! $expected_tree =~ ^[0-9a-f]{40}$ ]] ||
           ! git -C "$checkout" merge-base --is-ancestor "$old_pin" FETCH_HEAD ||
           ! git -C "$checkout" merge-base --is-ancestor "$old_base" "$old_pin"; then
            printf 'DXVK pin %s is missing from %s\n' "$pin" "$branch" >&2
            exit 1
        fi
        previous=$(git -C "$checkout" rev-parse HEAD)
        if ! git -C "$checkout" -c commit.gpgSign=false -c rerere.enabled=false \
                rebase --onto "$base" "$old_base" "$old_pin"; then
            git -C "$checkout" rebase --abort
            exit 1
        fi
        pin=$(git -C "$checkout" rev-parse HEAD)
        git -C "$checkout" checkout --detach "$previous"
        if [[ $(git -C "$checkout" rev-parse "$pin^{tree}") != "$expected_tree" ]]; then
            printf 'Rebased DXVK tree does not match the pin for %s\n' "$branch" >&2
            exit 1
        fi
    fi
    if ! git -C "$checkout" -c commit.gpgSign=false merge --no-ff --no-edit "$pin"; then
        git -C "$checkout" merge --abort
        exit 1
    fi
    if [[ $branch == dfr ]]; then
        # Keep the local DFR IPC change available to Actions without requiring
        # a second repository push before a Proton release can be built.
        if ! git -C "$checkout" -c commit.gpgSign=false am --3way "$patches/rs-dfr-settings-ipc.patch"; then
            git -C "$checkout" am --abort
            exit 1
        fi
    elif ! git -C "$checkout" -c commit.gpgSign=false am --3way "$patches/rs-qs-settings-ipc.patch"; then
        git -C "$checkout" am --abort
        exit 1
    fi
done

git -C "$checkout" submodule sync --recursive
git -C "$checkout" -c fetch.recurseSubmodules=false submodule update --init --recursive
bash "$patches/prepare-ge.sh" "$checkout"
printf 'DXVK %s prepared at %s\n' "$variant" "$(git -C "$checkout" rev-parse HEAD)"
