#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
root_dir="$(cd -- "$script_dir/../.." && pwd -P)"

rules_tmpl="$root_dir/postinstall/data/templates/power.rules"
rules_out="/etc/udev/rules.d/power.rules"

battery_cmd="$HOME/.local/bin/batterywarning"

[[ -f "$rules_tmpl" ]] || { echo "Missing power rules template: $rules_tmpl" >&2; exit 1; }

mkdir -p "$HOME/Pictures/Screenshots"

zsh_path="$(command -v zsh)"
if [[ -z "$zsh_path" ]]; then
  echo "Zsh not found" >&2
  exit 1
fi

user_name="${USER:-$(id -un)}"
uid_val="$(id -u)"
home_val="${HOME:?HOME not set}"

echo "Setting default shell to zsh for root and user $user_name"
sudo chsh -s "$zsh_path" root
chsh -s "$zsh_path" "$user_name"

echo "Adding batterywarning cron job (every 3 minutes)"
battery_job="*/3 * * * * $battery_cmd"
{
  crontab -l 2>/dev/null | grep -Fv "$battery_cmd" || true
  echo "$battery_job"
} | crontab -

echo "Installing udev power rule from template"
env UID="$uid_val" USER="$user_name" HOME="$home_val" \
  envsubst '${UID} ${USER} ${HOME}' <"$rules_tmpl" \
  | sudo tee "$rules_out" >/dev/null

echo "Configuring /etc/pam.d/login for gnome-keyring integration"
pam_login_file="/etc/pam.d/login"
pam_login_backup="/etc/pam.d/login.bak.$(date +%F-%H%M%S)"
sudo cp -a "$pam_login_file" "$pam_login_backup"

auth_line='auth       optional     pam_gnome_keyring.so'
sess_line='session    optional     pam_gnome_keyring.so auto_start'

if ! sudo grep -Eq \
  '^[[:space:]]*auth[[:space:]]+optional[[:space:]]+pam_gnome_keyring\.so([[:space:]]+.*)?$' \
  "$pam_login_file"; then
  sudo sed -i '/^auth[[:space:]]\+include[[:space:]]\+system-local-login$/a '"$auth_line"'' "$pam_login_file"
fi

if ! sudo grep -Eq \
  '^[[:space:]]*session[[:space:]]+optional[[:space:]]+pam_gnome_keyring\.so[[:space:]]+auto_start([[:space:]]+.*)?$' \
  "$pam_login_file"; then
  sudo sed -i '/^session[[:space:]]\+include[[:space:]]\+system-local-login$/a '"$sess_line"'' "$pam_login_file"
fi

echo "Configuration setup completed"
