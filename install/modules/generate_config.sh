#!/usr/bin/env bash
set -euo pipefail

umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

source "$script_dir/../lib/prompts.sh"
source "$script_dir/../lib/disk.sh"

hostname="$(prompt_required 'Enter Hostname')"
echo
timezone="$(prompt_default 'Enter Timezone' 'Asia/Kolkata')"
echo
username="$(prompt_required 'Enter Username')"
user_pw="$(prompt_password_pair 'User Password')"
echo
root_pw="$(prompt_password_pair 'Root Password')"

while true; do
  echo -e "\nAvailable Disks:"
  lsblk -d -o NAME,SIZE,TYPE --noheadings | awk '$3=="disk"{printf "/dev/%s\t%s\n",$1,$2}' || true

  while true; do
    device="$(prompt_default 'Select Disk' '/dev/sdX')"
    if is_valid_disk_device "$device"; then
      break
    fi
    echo "Invalid disk device: $device" >&2
  done

  boot_mib="$(prompt_default 'Boot Size (MiB)' '1024')"
  if ! [[ "$boot_mib" =~ ^[0-9]+$ ]] || [[ "$boot_mib" -le 0 ]]; then
    echo "Boot size must be a positive integer." >&2
    continue
  fi

  root_gib="$(prompt_required_int 'Root Size (GiB)')"

  echo "Note remaining size will be used for home"
  read -r -p "Press [enter] to continue or [q] to re-configure disks: " disk_confirm
  if [[ "$disk_confirm" != "q" && "$disk_confirm" != "Q" ]]; then
    break
  fi
done

hostname="$(trim_value "$hostname")"
timezone="$(trim_value "$timezone")"
username="$(trim_value "$username")"
device="$(trim_value "$device")"
boot_mib="$(trim_value "$boot_mib")"
root_gib="$(trim_value "$root_gib")"
root_pw="$(trim_value "$root_pw")"
user_pw="$(trim_value "$user_pw")"

state_dir="/tmp/dots-install-state"
mkdir -p "$state_dir"

config_path="$state_dir/user_configuration.env"

{
  printf 'HOSTNAME=%q\n' "$hostname"
  printf 'TIMEZONE=%q\n' "$timezone"
  printf 'DISK_DEVICE=%q\n' "$device"
  printf 'DISK_BOOT_SIZE_MIB=%q\n' "$boot_mib"
  printf 'DISK_ROOT_SIZE_GIB=%q\n' "$root_gib"
  printf 'ROOT_PASSWORD=%q\n' "$root_pw"
  printf 'USER_NAME=%q\n' "$username"
  printf 'USER_PASSWORD=%q\n' "$user_pw"
} >"$config_path"

unset root_pw user_pw

echo "Generated: $config_path"
