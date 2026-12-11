#!/usr/bin/env bash
# Apply the upstream GE-Proton DXVK patch series after merging the build inputs.
set -euo pipefail

patches=$(cd -- "$(dirname -- "$0")" && pwd)
cd -- "$1"

apply_patch() {
    patch --batch --forward --no-backup-if-mismatch -p1 < "$patches/$1"
}

apply_patch "layered-overlay-dxvk.patch"
# Keep child-rendering backpressure from repeatedly recreating launcher swapchains.
apply_patch "dxvk-preserve-swapchain-on-acquire-backpressure.patch"
apply_patch "dxgi-defer-initial-fullscreen-for-probe-swapchains.patch"
apply_patch "dxgi-follow-d3d12-fullscreen-client-resizes.patch"
# FFXIV: keep emulated fullscreen when focus moves to another window (#639).
apply_patch "dxgi-keep-fullscreen-on-focus-loss.patch"
# Black Desert also needs the matching Wine activation compatibility patch below.
apply_patch "black-desert-keep-fullscreen-on-focus-loss.patch"
# Assassin's Creed DX10: preserve fullscreen presentation across Alt+Tab.
apply_patch "assassins-creed-keep-fullscreen-on-focus-loss.patch"
# Swapchain colorspace instance-extension support is upstream in DXVK 3c40ca1b.
# Do not advertise HDR when Wine reports an SDR output, even with DXVK_HDR=1.
apply_patch "dxgi-respect-output-hdr-state.patch"
# Query the active output by default instead of requiring an HDR opt-in.
apply_patch "dxgi-auto-detect-hdr.patch"
# StarCraft II: avoid GPU hangs with D3D9 constant buffer streaming on Navi 10 (#790, #845).
apply_patch "starcraft2-disable-constant-buffer-streaming-on-navi10.patch"
