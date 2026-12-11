# RS Patches builds and releases

All three branches use the same upstream GE-Proton release and its DXVK submodule pin. The branch's `patches/dxvk/rs-variant` selects the build.

| Proton branch | DXVK features | Release tag example |
| --- | --- | --- |
| `dfr` | Dynamic foveated rendering and settings IPC | `GE-Proton11-17-DFR-1` |
| `quad-subdivision` | Quad subdivision | `GE-Proton11-17-QUAD-SUBDIVISION-1` |
| `rs-patches` | Both features | `GE-Proton11-17-RS-PATCHES-1` |

`patches/dxvk/prepare-rs.sh` merges the selected, pinned DXVK sources into the GE-Proton DXVK submodule's detached build checkout. The combined variant applies DFR first, followed by quad subdivision, then the GE-Proton DXVK patches. The source branches in the DXVK repository remain independent. `rs-dfr-settings-ipc.patch` carries the DFR IPC commit until the selected upstream DFR pin includes it. Update both `rs-refs` and this patch together when that happens.

## Build locally

From a disposable checkout of the desired Proton branch, initialize the submodules and run GE-Proton's prepare step. Then run the normal GE-Proton build.

```sh
git submodule update --init --recursive
./patches/protonprep-valve-staging.sh
mkdir build
cd build
../configure.sh --build-name=local-rs-x86_64 --container-engine=docker
make -j"$(nproc)" redist
```

To test just the DXVK integration, initialize only the DXVK submodule and run `bash patches/dxvk/prepare-rs.sh`. The resulting `dxvk/` tree can be built with its `package-release.sh`. Use a fresh DXVK checkout at the GE-Proton pin for each variant.

## GitHub Actions

Pushing a variant branch builds it and uploads the x86-64 Proton `.tar.zst` and SHA-512 checksum as a development artifact. An annotated tag on a variant commit builds that commit and publishes the archive and checksum to its own GitHub Release. The tag must be `VERSION`, then the uppercase variant name, then a positive revision number. Existing archive and checksum pairs are preserved on reruns.

For a GE-Proton update, start from the same new upstream release on all three Proton branches. Check `patches/dxvk/rs-refs`, build all variants, and create new annotated tags for that release. The repository's GitHub Actions setting must permit the release job to write repository contents.
