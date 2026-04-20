#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
root_dir="$(cd -- "$script_dir/../.." && pwd -P)"

dot_dir="$root_dir/dotfiles"
zshrc_src="$dot_dir/.zshrc"
dot_config="$dot_dir/.config"
dot_local="$dot_dir/.local"

[[ -d "$dot_config" ]] || { echo "Missing dotfiles dir: $dot_config" >&2; exit 1; }
[[ -d "$dot_local" ]] || { echo "Missing dotfiles dir: $dot_local" >&2; exit 1; }
[[ -f "$zshrc_src" ]] || { echo "Missing file: $zshrc_src" >&2; exit 1; }

echo "Stowing dotfiles into $HOME"
mkdir -p "$HOME/.config" "$HOME/.local"

stow --dir="$dot_config" --target="$HOME/.config" --ignore='^systemd($|/)' .

mkdir -p "$HOME/.config/systemd"
stow --dir="$dot_config/systemd" --target="$HOME/.config/systemd" --no-folding .

mkdir -p "$HOME/.local/bin"
stow --dir="$dot_local/bin" --target="$HOME/.local/bin" --no-folding .

wallpaper_src="$dot_local/share/wallpapers"
wallpaper_dst="$HOME/.local/share/wallpapers"
mkdir -p "$HOME/.local/share"
ln -s "$wallpaper_src" "$wallpaper_dst"

cp "$zshrc_src" "$HOME/.zshrc"

echo "Dotfiles setup completed"
