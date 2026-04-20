#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "This script must be run as root" >&2
  exit 1
fi

if [[ ! -d /sys/firmware/efi ]]; then
  echo "UEFI not detected; this installer is UEFI-only" >&2
  exit 1
fi

echo "Running install pipeline"
"$script_dir/install/main.sh"

state_dir="/tmp/dots-install-state"
config_path="$state_dir/user_configuration.env"

if [[ ! -r "$config_path" ]]; then
  echo "Missing config: $config_path" >&2
  exit 1
fi

source "$config_path"

username="${USER_NAME:-}"
if [[ -z "$username" ]]; then
  echo "Missing USER_NAME in $config_path" >&2
  exit 1
fi

if ! arch-chroot /mnt /usr/bin/id -u "$username" >/dev/null 2>&1; then
  echo "User $username missing in chroot" >&2
  exit 1
fi

echo "Cleaning temporary installer state"
rm -rf /mnt/root/dots-install /tmp/dots-install-state

target_home="/mnt/home/$username"
target_repo="$target_home/dots"

echo "Copying project to $target_repo"
mkdir -p "$target_home"
cp -a "$script_dir" "$target_repo"
arch-chroot /mnt /usr/bin/chown -R "$username:$username" "/home/$username/dots"

echo "Running postinstall as $username in chroot"
arch-chroot /mnt /usr/bin/runuser -u "$username" -- /bin/bash -lc \
  "cd /home/$username/dots && ./postinstall/main.sh" \
  || { echo "Postinstall failed in chroot" >&2; exit 1; }

echo "Installation and postinstall completed"
read -r -p "Press [enter] to reboot: "
reboot
