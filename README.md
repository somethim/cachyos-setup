# CachyOS setup

A light Hyprland desktop for one ThinkPad (AMD Ryzen, NPU, Goodix fingerprint reader).
It is for CachyOS. For plain Arch Linux, use the separate `arch-setup` repository. `bootstrap.sh` stops on other systems.

There is no big desktop shell. It uses small tools: Hyprland, waybar, mako, fuzzel, kitty, hyprlock, hypridle and hyprpaper. The colours are Nord.

## Install

1. Run the CachyOS installer.
2. Choose **no desktop** (minimal) or **Hyprland**. Use **btrfs** with **LUKS** encryption if you want disk encryption.
3. Reboot and log in. Run:
   ```sh
   git clone https://github.com/somethim/cachyos-setup.git ~/Work/cachyos-setup
   cd ~/Work/cachyos-setup
   ./bootstrap.sh
   ```
4. Reboot. The disk password is asked at boot. Then your user logs in on tty1 by itself and Hyprland starts. `hyprlock` is the screen lock.

The script keeps the CachyOS repositories, the CachyOS kernel and its `paru`. It does not add anything for them.
If you picked the Hyprland option, the CachyOS config may exist in `~/.config/hypr`. The script moves old files to `*.bak`.

## What bootstrap.sh does

You can run it many times. It does this:

1. Installs the packages in `packages.txt` with pacman. CachyOS already has `multilib`. `cachyos-gaming-meta` replaces `wine` and `winetricks` (Wine, Proton, Winetricks).
2. Installs `paru` from the CachyOS repository. Installs the packages in `aur.txt`.
3. Installs Superwhisper with the vendor installer. Superwhisper is not in the AUR.
4. Links every file in `config/` into `~/.config` (and `XCompose` to `~/.XCompose`). An old file moves to `*.bak`.
5. Adds a block to `~/.bash_profile` that starts Hyprland on tty1.
6. Sets browser policies: Chromium and Brave get the same extensions (uBlock Origin, Dark Reader and others). Brave Origin is the default browser (`config/mimeapps.list`).
7. Makes the empty folders `~/Work`, `~/Projects`, `~/Learning`, `~/Documents`, `~/Pictures`, `~/Downloads`, `~/Videos` and `~/Music`. It does not clone any repository.
8. Sets autologin on tty1 (`/etc/systemd/system/getty@tty1.service.d/autologin.conf`, Arch wiki "getty"). The LUKS disk password is still asked at boot.
9. Sets up PAM: fingerprint for `sudo` and `polkit-1` (1Password), and the keyring unlock at login.
10. Sets the NPU limit: `memlock unlimited` for your user. Adds you to the groups `video`, `input`, `lp` and `render`.
11. Enables services: NetworkManager, bluetooth, power-profiles-daemon, tailscaled, upower, and the pipewire user units.

Programs that you get:

| Group | Programs |
|---|---|
| Session | Hyprland, uwsm, waybar, mako, fuzzel, kitty, hyprlock, hypridle, hyprpaper, hyprpicker, hyprpolkitagent |
| Input | fcitx5 with word completion, XCompose, Shift+Caps Lock is Compose |
| Dictation | Superwhisper |
| Security | fprintd (fingerprint), 1Password, gnome-keyring, Tailscale |
| NPU | amdxdna driver (in the kernel), XRT, FastFlowLM (`flm`) |
| Browsers | Brave Origin (default), Chromium, Ladybird, Tor Browser |
| Chat and mail | Thunderbird, Zoho Mail, ZapZap, WeChat, Discord, Slack |
| Media | Spotify, mpv, imv, Papers, Calibre, Blender, Typora |
| Games | Steam, Heroic, RetroArch (melonDS, mGBA), Wine and Proton (`cachyos-gaming-meta`), Winetricks, GameMode |
| Files and tools | Nautilus, Sushi, Baobab, GNOME Disks, Calculator, Zed, Android Studio, AnyDesk, LocalSend |

## First steps after the script

* Add your fingerprint: `fprintd-enroll`.
* Join Tailscale: `sudo tailscale up`.
* Check the NPU (after a new login): `ulimit -l` shows `unlimited`. `xrt-smi examine` shows the NPU. `flm validate` shows no error.
* Get the NPU model: `flm pull qwen3.5:9b`. Start the server: `systemctl --user start flm-server`. The API is on `127.0.0.1:52625`.
* Brave Origin: choose "Proceed with Origin for free" at the first start.
* Mobile: LibreWolf has no mobile app. Brave (mobile) has built-in ad blocking (Shields) and sync.
* Press `Ctrl+Alt+H` to turn word completion on or off.

## Update

* System and AUR: `paru -Syu`.
* This repository: `git pull`, then `./bootstrap.sh`.
* Config files are links. You change a file in `config/` and the change is live. Reload Hyprland with `hyprctl reload`.
* Superwhisper: `superwhisper update`.

## Keys

`Super` is the Windows key.

| Keys | Action |
|---|---|
| Super+Return | Terminal (kitty) |
| Super+Space | App launcher (fuzzel) |
| Super+Escape | Power menu (lock, suspend, log out, reboot, shut down) |
| Super+Ctrl+L | Lock |
| Super+W | Close window |
| Super+F | Full screen |
| Super+T | Float or tile the window |
| Super+Alt+F | Column width: half or full |
| Super+Left, Right, Up, Down | Move focus |
| Super+Shift+Left, Right | Move window |
| Super+1 to 9 | Go to workspace (Shift moves the window) |
| Super+S | Scratchpad (Shift moves the window there) |
| Super+Shift+E | Show or hide the mail workspace (Thunderbird and Zoho Mail) |
| Super+Shift+Alt+E | New email |
| Super+Alt+E | Zoho Mail |
| Super+Shift+B | Default browser |
| Super+Shift+F | Files (Nautilus) |
| Super+Shift+N | Editor (Zed) |
| Super+Shift+A | Claude |
| Super+Shift+Alt+A | ChatGPT |
| Super+Shift+G | WhatsApp (ZapZap) |
| Super+Shift+M | Spotify |
| Super+Shift+Q | Calculator |
| Super+Shift+W | New note in Neovim |
| Super+Shift+/ | 1Password quick access |
| Super+Ctrl+V | Clipboard history |
| Super+Ctrl+C | Pick a colour |
| Print | Screenshot of an area (to `~/Pictures` and the clipboard) |
| Alt+Print | Start or stop screen recording (to `~/Videos`) |
| Alt+Space | Start or stop dictation |
| Copilot key | Hold to dictate. Release to stop. |
| Ctrl+Alt+H | Word completion on or off (fcitx5) |
| Shift+Caps Lock | Compose key |
| Space Compose, then n, e or b | Your name, your email, a blank mark (`config/XCompose`) |
| Super+; | Quick phrases (fcitx5) |
| Volume, brightness and media keys | As printed on the keys |
| Three-finger swipe | Change workspace |
