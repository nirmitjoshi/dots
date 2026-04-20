#!/usr/bin/env bash

partition_path() {
  local dev="$1"
  local num="$2"
  if [[ "$dev" =~ [0-9]$ ]]; then
    printf '%sp%s' "$dev" "$num"
  else
    printf '%s%s' "$dev" "$num"
  fi
}

target_partition_paths() {
  local device="$1"
  local idx
  for idx in 1 2 3; do
    partition_path "$device" "$idx"
    printf '\n'
  done
}

is_valid_disk_device() {
  local device="$1"
  [[ -b "$device" ]] && [[ "$(lsblk -d -n -o TYPE "$device" 2>/dev/null)" == "disk" ]]
}

disk_has_mounted_partitions() {
  local device="$1"
  lsblk -n -r -o MOUNTPOINT "$device" | grep -q .
}

unmount_target_partitions() {
  local device="$1"
  local part targets idx
  local parts=()

  mapfile -t parts < <(target_partition_paths "$device")
  for part in "${parts[@]}"; do
    mapfile -t targets < <(findmnt -rn -S "$part" -o TARGET 2>/dev/null || true)
    for ((idx=${#targets[@]} - 1; idx >= 0; idx--)); do
      umount "${targets[$idx]}" || return 1
    done
  done
}

unmount_target_tree() {
  if mountpoint -q /mnt; then
    umount -A --recursive /mnt || true
  fi
}

partition_disk_with_sgdisk() {
  local device="$1"
  local boot_mib="$2"
  local root_gib="$3"

  if disk_has_mounted_partitions "$device"; then
    return 1
  fi

  unmount_target_tree

  sgdisk -Z "$device"
  sgdisk -a 2048 -o "$device"
  sgdisk \
    -n 1::+"${boot_mib}"M --typecode=1:ef00 --change-name=1:EFIBOOT \
    -n 2::+"${root_gib}"G --typecode=2:8300 --change-name=2:ROOT \
    -n 3::-0 --typecode=3:8300 --change-name=3:HOME \
    "$device"

  partprobe "$device"
}

format_partition_filesystems() {
  local device="$1"
  local parts=()

  mapfile -t parts < <(target_partition_paths "$device")

  unmount_target_partitions "$device" || return 1

  mkfs.fat -F 32 -n EFI "${parts[0]}"
  mkfs.ext4 -F -L root "${parts[1]}"
  mkfs.ext4 -F -L home "${parts[2]}"
}

mount_partition_filesystems() {
  local device="$1"
  local parts=()

  mapfile -t parts < <(target_partition_paths "$device")

  unmount_target_partitions "$device" || return 1

  mount "${parts[1]}" /mnt
  mkdir -p /mnt/boot /mnt/home
  mount "${parts[0]}" /mnt/boot
  mount "${parts[2]}" /mnt/home
}
