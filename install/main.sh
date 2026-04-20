#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
root_dir="$(cd -- "$script_dir/.." && pwd -P)"

mod_dir="$script_dir/modules"

enable_parallel_downloads() {
  local conf="$1"
  [[ -f "$conf" ]] || return
  if ! sed -i 's/^#ParallelDownloads/ParallelDownloads/' "$conf"; then
    echo "Failed enabling parallel downloads" >&2
  fi
}

enable_parallel_downloads /etc/pacman.conf

echo "Installing installer dependencies"
if ! pacman -Sy --noconfirm archlinux-keyring; then
  echo "Failed to refresh archlinux-keyring" >&2
  exit 1
fi
pacman -S --noconfirm --needed \
  pacman-contrib curl reflector arch-install-scripts \
  gptfdisk parted dosfstools e2fsprogs \
  || {
    echo "Failed to install installer dependencies" >&2
    exit 1
  }

clear
echo "Generating config with generate_config module"
"$mod_dir/generate_config.sh"

echo "Refreshing mirrorlist"
reflector --country IN --protocol https --latest 10 --sort rate --save /etc/pacman.d/mirrorlist

echo "Running base_install module"
"$mod_dir/base_install.sh"

enable_parallel_downloads /mnt/etc/pacman.conf

state_dir="/tmp/dots-install-state"
config_path="$state_dir/user_configuration.env"

echo "Preparing chroot installer files"

target_state_dir="/mnt/root/dots-install"
mkdir -p "$target_state_dir"
cp -a "$root_dir/install" "$target_state_dir/"
cp "$config_path" "$target_state_dir/user_configuration.env"

echo "Running configure_system_install in chroot"

arch-chroot /mnt /bin/bash \
  /root/dots-install/install/modules/configure_system_install.sh \
  /root/dots-install/user_configuration.env
