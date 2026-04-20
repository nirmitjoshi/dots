#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
root_dir="$(cd -- "$script_dir/../.." && pwd -P)"

pacman_list="$root_dir/postinstall/data/packages/pacman.txt"
aur_list="$root_dir/postinstall/data/packages/aur.txt"

[[ -f "$pacman_list" ]] || { echo "Missing package list: $pacman_list" >&2; exit 1; }
[[ -f "$aur_list" ]] || { echo "Missing package list: $aur_list" >&2; exit 1; }

mapfile -t pacman_packages < <(grep -Ev '^[[:space:]]*($|#)' "$pacman_list")

echo "Syncing package databases and installing pacman packages"
if [[ "${#pacman_packages[@]}" -gt 0 ]]; then
  sudo pacman -Syu --needed --noconfirm
  sudo pacman -S --needed --noconfirm "${pacman_packages[@]}"
else
  echo "No pacman packages listed, skipping"
fi

if ! grep -q "GenuineIntel" /proc/cpuinfo; then
  echo "Non-Intel CPU detected; install correct microcode and GPU drivers manually" >&2
  exit 1
fi

echo "Intel CPU detected, installing Intel microcode and graphics stack"
sudo pacman -S --needed --noconfirm intel-ucode mesa vulkan-intel intel-media-driver libva-utils

rustup default stable # required for paru

if ! command -v paru >/dev/null 2>&1; then
  echo "Installing paru AUR helper"
  tmpdir="$(mktemp -d)"
  trap 'rm -rf "$tmpdir"' EXIT
  git clone https://aur.archlinux.org/paru.git "$tmpdir/paru"
  (
    cd "$tmpdir/paru"
    makepkg -si --noconfirm
  )
fi

mapfile -t aur_packages < <(grep -Ev '^[[:space:]]*($|#)' "$aur_list")

if [[ "${#aur_packages[@]}" -gt 0 ]]; then
  echo "Installing AUR packages with paru"
  paru -S --needed --noconfirm "${aur_packages[@]}"
else
  echo "No AUR packages listed, skipping"
fi

echo "Installing global npm tools"
sudo npm i -g @openai/codex
sudo npm i -g @github/copilot
