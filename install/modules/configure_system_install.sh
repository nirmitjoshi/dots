#!/usr/bin/env bash
set -euo pipefail

config_path="${1:?config path required}"

[[ -r "$config_path" ]] || { echo "Missing config: $config_path" >&2; exit 1; }

source "$config_path"

hostname="${HOSTNAME:-}"
timezone="${TIMEZONE:-}"
install_user="${USER_NAME:-}"
root_pw="${ROOT_PASSWORD:-}"
user_pw="${USER_PASSWORD:-}"

[[ -n "$hostname" ]] || { echo "Missing HOSTNAME" >&2; exit 1; }
[[ -n "$timezone" ]] || { echo "Missing TIMEZONE" >&2; exit 1; }
[[ -n "$install_user" ]] || { echo "Missing USER_NAME" >&2; exit 1; }
[[ -n "$root_pw" ]] || { echo "Missing ROOT_PASSWORD" >&2; exit 1; }
[[ -n "$user_pw" ]] || { echo "Missing USER_PASSWORD" >&2; exit 1; }
[[ -f "/usr/share/zoneinfo/$timezone" ]] || { echo "Invalid timezone: $timezone" >&2; exit 1; }

echo "Configuring timezone and clock"
ln -sf "/usr/share/zoneinfo/$timezone" /etc/localtime
hwclock --systohc

echo "Configuring locale"
if ! grep -Eq '^en_US\.UTF-8[[:space:]]+UTF-8$' /etc/locale.gen; then
  sed -i 's/^#\s*en_US\.UTF-8\s\+UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
fi
locale-gen
printf 'LANG=en_US.UTF-8\n' >/etc/locale.conf

echo "Configuring hostname and hosts file"
printf '%s\n' "$hostname" >/etc/hostname
cat >/etc/hosts <<EOF
127.0.0.1 localhost
::1 localhost
127.0.1.1 $hostname.localdomain $hostname
EOF

echo "Configuring users"
printf 'root:%s\n' "$root_pw" | chpasswd

if id -u "$install_user" >/dev/null 2>&1; then
  usermod -aG wheel -s /bin/bash "$install_user"
else
  useradd -m -G wheel -s /bin/bash "$install_user"
fi

printf '%s:%s\n' "$install_user" "$user_pw" | chpasswd
unset root_pw user_pw

echo "Configuring passwordless sudo for wheel"
mkdir -p /etc/sudoers.d
printf '%%wheel ALL=(ALL:ALL) NOPASSWD: ALL\n' >/etc/sudoers.d/10-wheel-install
chmod 440 /etc/sudoers.d/10-wheel-install

echo "Enabling system time sync"
systemctl enable systemd-timesyncd

echo "Installing GRUB bootloader"
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg

echo "System configuration completed"
