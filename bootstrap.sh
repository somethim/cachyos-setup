#!/usr/bin/env bash
# Set up a light Hyprland desktop on CachyOS (after the CachyOS installer).
# It keeps the CachyOS repositories, kernel and paru.
# Run as your normal user. It is safe to run again.
set -euo pipefail

DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

say() { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
list() { grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$1"; }
have_systemd() { [[ -d /run/systemd/system ]]; }
have_user_systemd() { have_systemd && systemctl --user show-environment >/dev/null 2>&1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not as root."
command -v pacman >/dev/null || die "This is not an Arch based system."
command -v sudo >/dev/null || die "sudo is missing. Install it and add your user to the wheel group."
grep -qi '^ID=cachyos' /etc/os-release || die "This is not CachyOS. Use the arch-setup repository instead (~/Work/arch-setup)."

say "Asking for sudo once"
sudo -v

# --- pacman packages -------------------------------------------------------
say "Installing packages from packages.txt"
mapfile -t PKGS < <(list "$DIR/packages.txt")
sudo pacman -Syu --needed --noconfirm "${PKGS[@]}"

# --- paru and AUR packages -------------------------------------------------
if ! command -v paru >/dev/null; then
  say "Installing paru from the CachyOS repository"
  sudo pacman -S --needed --noconfirm paru
fi
say "Installing packages from aur.txt"
mapfile -t AUR < <(list "$DIR/aur.txt")
paru -S --needed --noconfirm --skipreview "${AUR[@]}"

# --- Superwhisper (not in the AUR: the vendor installer) ---------------------
if ! command -v superwhisper >/dev/null && [[ ! -x $HOME/.local/bin/superwhisper ]]; then
  say "Installing Superwhisper"
  tmp=$(mktemp -d)
  curl -fsSL https://tux.superwhisper.com/install.sh -o "$tmp/install.sh"
  sh "$tmp/install.sh"
  rm -rf "$tmp"
fi

# --- config files: link every file of config/ into ~/.config ---------------
say "Linking config files"
link() { # link SOURCE TARGET
  mkdir -p "$(dirname "$2")"
  if [[ -e $2 || -L $2 ]] && [[ $(readlink -f "$2") != "$1" ]]; then
    mv "$2" "$2.bak"
    echo "Old $2 saved as $2.bak"
  fi
  ln -sfn "$1" "$2"
}
while IFS= read -r -d '' f; do
  rel=${f#"$DIR/config/"}
  if [[ $rel == XCompose ]]; then link "$f" "$HOME/.XCompose"; else link "$f" "${XDG_CONFIG_HOME:-$HOME/.config}/$rel"; fi
done < <(find "$DIR/config" -type f -print0)

# Start Hyprland by itself on tty1 (uwsm checks that it may start).
marker='# cachyos-setup: start Hyprland on tty1'
if ! grep -qsF "$marker" "$HOME/.bash_profile"; then
  cat >> "$HOME/.bash_profile" <<PROFILE

$marker
if [ -z "\${WAYLAND_DISPLAY:-}" ] && [ "\${XDG_VTNR:-}" = 1 ] && uwsm check may-start; then
  exec uwsm start hyprland.desktop
fi
PROFILE
fi

# --- system files ----------------------------------------------------------
say "Installing browser policies"
sudo install -Dm644 "$DIR/etc/chromium-policies.json" /etc/chromium/policies/managed/extensions.json
sudo install -Dm644 "$DIR/etc/chromium-policies.json" /etc/brave/policies/managed/extensions.json

say "Setting up home folders"
xdg-user-dirs-update
mkdir -p "$HOME"/{Work,Projects,Learning,Documents,Pictures,Downloads,Videos,Music}

say "Setting up autologin on tty1"
# Arch wiki "getty": the user logs in by itself. The disk password (LUKS) is still asked at boot.
autologin=/etc/systemd/system/getty@tty1.service.d/autologin.conf
want=$(sed "s/@USER@/$USER/" <<'AUTOLOGIN'
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty -o '-p -f -- \\u' --noclear --autologin @USER@ %I $TERM
AUTOLOGIN
)
if [[ $(sudo cat "$autologin" 2>/dev/null) != "$want" ]]; then
  sudo install -d /etc/systemd/system/getty@tty1.service.d
  printf '%s\n' "$want" | sudo tee "$autologin" >/dev/null
  ! have_systemd || sudo systemctl daemon-reload
fi

say "Setting up PAM (fingerprint, keyring)"
# Fingerprint for sudo and polkit (1Password): Arch wiki "fprint".
for svc in sudo polkit-1; do
  f=/etc/pam.d/$svc
  # New PAM versions keep the default file in /usr/lib/pam.d. A copy in /etc/pam.d takes over.
  [[ -f $f || ! -f /usr/lib/pam.d/$svc ]] || sudo cp "/usr/lib/pam.d/$svc" "$f"
  if [[ -f $f ]] && ! grep -q pam_fprintd "$f"; then
    sudo sed -i '0,/^auth/s/^auth/auth       sufficient   pam_fprintd.so\nauth/' "$f"
  fi
done
# Unlock the keyring at the tty login: Arch wiki "GNOME/Keyring".
[[ -f /etc/pam.d/login || ! -f /usr/lib/pam.d/login ]] || sudo cp /usr/lib/pam.d/login /etc/pam.d/login
if [[ -f /etc/pam.d/login ]] && ! grep -q pam_gnome_keyring /etc/pam.d/login; then
  sudo sed -i '0,/^auth/s/^auth/auth       optional     pam_gnome_keyring.so\nauth/' /etc/pam.d/login
  echo 'session    optional     pam_gnome_keyring.so auto_start' | sudo tee -a /etc/pam.d/login >/dev/null
fi
if command -v lsusb >/dev/null && ! lsusb | grep -q '27c6:6594'; then
  warn "The Goodix 27c6:6594 fingerprint reader is not on the USB bus."
fi

say "Setting NPU limits"
# The NPU driver pins the memory of the model. `flm validate` must show "Memlock Limit: infinity".
limits="$USER - memlock unlimited"
if ! grep -qsx "$limits" /etc/security/limits.d/99-npu.conf; then
  sudo mkdir -p /etc/security/limits.d
  echo "$limits" | sudo tee /etc/security/limits.d/99-npu.conf >/dev/null
fi
sudo usermod -aG video,input,lp,render "$USER"
modinfo amdxdna >/dev/null 2>&1 || warn "The kernel has no amdxdna driver. Use a kernel 6.14 or newer."

# --- services --------------------------------------------------------------
say "Enabling services"
if have_systemd; then
  sudo systemctl enable --now NetworkManager.service bluetooth.service power-profiles-daemon.service tailscaled.service
  sudo systemctl enable --now upower.service fwupd-refresh.timer
else
  warn "systemd is not running. Skipping system services."
fi
if have_user_systemd; then
  systemctl --user enable --now pipewire.socket pipewire-pulse.socket wireplumber.service
  systemctl --user daemon-reload
else
  warn "No systemd user session. Log in on a console and run this script again to enable pipewire."
fi

cat <<DONE

Done. Next steps:
  1. Log out and in again (groups and the memlock limit need a new login).
  2. Add your fingerprint:  fprintd-enroll
  3. Join Tailscale:        sudo tailscale up
  4. NPU check:             xrt-smi examine ; flm validate
  5. Download the NPU model, then start the server:
       flm pull qwen3.5:9b ; systemctl --user start flm-server
Hyprland starts on tty1 by itself at boot (autologin). The disk password is still asked.
DONE
