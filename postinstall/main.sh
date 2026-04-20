#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  echo "Run this script as a regular user with sudo privileges" >&2
  exit 1
fi

echo "Installing postinstall module dependencies"
sudo pacman -S --noconfirm --needed \
  stow gettext git base-devel rustup npm cronie zsh \
  || { echo "Failed to install postinstall dependencies" >&2; exit 1; }

mod_dir="$script_dir/modules"

"$mod_dir/install_packages.sh"
"$mod_dir/stow_dotfiles.sh"
"$mod_dir/configure_system_postinstall.sh"
"$mod_dir/configure_services.sh"
