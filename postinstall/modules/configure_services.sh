#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
root_dir="$(cd -- "$script_dir/../.." && pwd -P)"

sys_svc="$root_dir/postinstall/data/services/system.txt"
niri_svc="$root_dir/postinstall/data/services/niri_wants.txt"

[[ -f "$sys_svc" ]] || { echo "Missing service list: $sys_svc" >&2; exit 1; }
[[ -f "$niri_svc" ]] || { echo "Missing service list: $niri_svc" >&2; exit 1; }

mapfile -t system_services <"$sys_svc"
mapfile -t niri_wants <"$niri_svc"

is_valid_list_item() {
  local item="$1"
  [[ -n "$item" ]] || return 1
  [[ "$item" =~ ^[[:space:]]*# ]] && return 1
  return 0
}

find_user_unit_source() {
  local unit="$1"
  local candidates=(
    "$HOME/.config/systemd/user/$unit"
    "/etc/systemd/user/$unit"
    "/usr/lib/systemd/user/$unit"
  )

  local candidate
  for candidate in "${candidates[@]}"; do
    [[ -f "$candidate" ]] && {
      printf '%s' "$candidate"
      return 0
    }
  done

  return 1
}

link_user_unit() {
  local unit="$1"
  local target_dir="$2"

  local source
  source="$(find_user_unit_source "$unit")" || {
    echo "User unit $unit not found, skipping"
    return
  }

  mkdir -p "$target_dir"
  ln -snf "$source" "$target_dir/$unit"
  echo "Linked $unit -> $target_dir"
}

echo "Enabling system services"
for svc in "${system_services[@]}"; do
  is_valid_list_item "$svc" || continue
  sudo systemctl enable "$svc"
done

echo "Applying persistent user service links"

user_systemd_dir="$HOME/.config/systemd/user"
default_wants="$user_systemd_dir/default.target.wants"
niri_wants_dir="$user_systemd_dir/niri.service.wants"

mkdir -p "$default_wants" "$niri_wants_dir"

for unit in "${niri_wants[@]}"; do
  is_valid_list_item "$unit" || continue
  link_user_unit "$unit" "$niri_wants_dir"
done

link_user_unit "plasma-polkit-agent.service" "$default_wants"
link_user_unit "syncthing.service" "$default_wants"

echo "Service setup completed"
