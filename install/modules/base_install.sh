#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

source "$script_dir/../lib/disk.sh"

timedatectl set-ntp true

state_dir="/tmp/dots-install-state"
config_path="$state_dir/user_configuration.env"

[[ -r "$config_path" ]] || { echo "Missing config: $config_path" >&2; exit 1; }

source "$config_path"

boot_mib="${DISK_BOOT_SIZE_MIB:-}"
root_gib="${DISK_ROOT_SIZE_GIB:-}"
device="${DISK_DEVICE:-}"

[[ -n "$device" ]]   || { echo "Missing DISK_DEVICE" >&2; exit 1; }
[[ -n "$boot_mib" ]] || { echo "Missing DISK_BOOT_SIZE_MIB" >&2; exit 1; }
[[ -n "$root_gib" ]] || { echo "Missing DISK_ROOT_SIZE_GIB" >&2; exit 1; }

echo "Partitioning $device"
partition_disk_with_sgdisk "$device" "$boot_mib" "$root_gib" || { echo "Failed to partition $device" >&2; exit 1; }

echo "Formatting partitions on $device"
format_partition_filesystems "$device" || { echo "Failed to format partitions (disk may be mounted): $device" >&2; exit 1; }

echo "Mounting partitions on $device"
mount_partition_filesystems "$device" || { echo "Failed to mount partitions (disk may be mounted): $device" >&2; exit 1; }

echo "Installing base system and kernel"
pacstrap /mnt \
  base base-devel linux linux-headers linux-firmware \
  grub efibootmgr sudo \
  --noconfirm --needed

echo "Generating fstab"
mkdir -p /mnt/etc
genfstab -U /mnt > /mnt/etc/fstab

echo "Generated: /mnt/etc/fstab"
