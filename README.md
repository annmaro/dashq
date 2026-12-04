# dashq

`dashq` is a lightweight, modular desktop shell and status bar suite built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Designed for Wayland dynamic tiling setups (MangoWM, Niri, Hyprland, Sway) on NixOS, Arch, and Fedora, it provides declarative or JSON configuration, instant hot-reloading, live Matugen theming, and tight desktop widget integration without the bulk.

## Previews

![Preview 5](assets/Preview5.png)

![Preview 6](assets/Preview6.png)

![Preview 7](assets/Preview7.png)

![Preview 8](assets/Preview8.png)

## Features

- **Modular Bar Layout**: Three configurable sections (`start`, `center`, `end`) with ordered QML widgets:
  - **Start**: App Launcher, Workspace Tags, Focused Window
  - **Center**: Clock, Music / Media Controls
  - **End**: Battery, Weather, System Info, Clipboard History, Brightness, Network, Volume, System Tray, Notifications, Control Center
- **Customizable Control Center**: Declarative grid layout (`wifi`, `audio_out`, `bluetooth`, `audio_in`, `dnd`, `nightmode`, `vpn`, `disk`, and more) with configurable column/row spans (`spanW`, `spanH`).
- **Live Matugen Theming**: Watches `MatugenColors.qml` for automatic color scheme updates.
- **Built-in Lockscreen**: Hyprlock-style Wayland session lock (`ext-session-lock-v1`) with PAM authentication, blurred screen/wallpaper background, clock, avatar, battery/media status, and `dashq lock` / `dashq-lock` CLI support (no `swaylock` required).
- **Declarative NixOS / Home Manager Integration**: Provided as a Nix flake with a `homeModules.dashq` module, `config.json` generation, and optional `systemd` user service.
- **IPC Support**: Toggle bar popups (`popup toggle <name>`) and lock the session (`lock lock`) programmatically via Quickshell IPC.

## Installation & Usage

### Nix Flake (Home Manager)

Add `dashq` to your flake inputs and import `dashq.homeModules.dashq` (or `dashq.homeModules.default`):

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    dashq.url = "github:annmaro/dashq"; # or your fork/local path
  };
}
```

Enable and configure it in your Home Manager configuration:

```nix
{
  programs.dashq = {
    enable = true;
    systemd.enable = true;

    bar.opacity = 0.78;
    weather.hideCity = true;
  };
}
```

See [`nix/options.nix`](nix/options.nix) for all available options (`bar.widgets`, `controlCenter.layout`, `matugenPath`, etc.).

### Non-NixOS (Arch, Fedora, Void, Gentoo)

#### 1. Install Dependencies

**Core & Widget Backends (required for full widget functionality):**
- `quickshell` (UI shell)
- `python3`, `jq`, `gawk`, `procps-ng` / `procps` (helper scripts & weather)
- `brightnessctl` (brightness widget & control center)
- `networkmanager` (`nmcli`, network widget & VPN toggle)
- `bluez` / `bluez-utils` (`bluetoothctl`, Bluetooth toggle)
- `cliphist`, `wl-clipboard` (clipboard history & layout export)
- `fnott` (notification center & DND toggle)
- `wlsunset` (optional, night mode toggle)
- `matugen` (optional, live color scheme generation)
- Optional launcher/utilities referenced by bar buttons: `fuzzel`, `foot`, `btop`, `thunar`

**Arch Linux:**
```bash
# Install Quickshell from the AUR (using yay or paru)
yay -S quickshell-git

# Install runtime dependencies
sudo pacman -S --needed python jq gawk procps-ng brightnessctl networkmanager bluez-utils cliphist wl-clipboard fnott wlsunset
```

**Fedora:**
```bash
# Enable Quickshell COPR (or build Quickshell from source)
sudo dnf copr enable errornointernet/quickshell
sudo dnf install quickshell

# Install runtime dependencies
sudo dnf install python3 jq gawk procps-ng brightnessctl NetworkManager bluez cliphist wl-clipboard fnott wlsunset
```

**Void Linux & Gentoo:**
- **Gentoo**: `quickshell` is available via the **GURU** overlay (`gui-apps/quickshell`) or by building from source, alongside standard Gentoo packages for the widget backends.
- **Void Linux**: Build `quickshell` from source (or via a custom `xbps-src` template) with Qt6, and ensure `dbus`, `pipewire`, `upower`, and `elogind` (or `seatd` with `XDG_RUNTIME_DIR` set) are running in your Wayland session.
- **Non-systemd note (`runit` / `OpenRC`)**: `dashq` itself is init-agnostic, except [`scripts/notify-logger.sh`](scripts/notify-logger.sh), which uses `busctl` (from `systemd`) to record notification history. Without `busctl`, everything else in `dashq` works normally; only persistent notification history in the Notifications popup is unavailable. (`controlcenter.sh` also checks `busctl` for an AccountsService avatar, but falls back to `~/.face` automatically.)

#### 2. Install & Run

Clone the repository and run `./install.sh` (links `quickshell/` to `~/.config/quickshell/dashq`, installs `dashq-*` helper commands to `~/.local/bin/`, and creates a starter `~/.config/dashq/config.json` from [`quickshell/config.default.json`](quickshell/config.default.json)):

```bash
git clone https://github.com/annmaro/dashq.git ~/dashq
cd ~/dashq
./install.sh

# Ensure ~/.local/bin is in your PATH, then launch:
qs -c dashq
```

To record notification history for the Notifications widget, start `dashq-notify-logger &` in your compositor config (or as a systemd user service).

#### 3. Configuration (JSON)

Non-Nix users can edit `~/.config/dashq/config.json` directly (changes hot-reload automatically). See [`quickshell/config.default.json`](quickshell/config.default.json) for all available keys (`bar.opacity`, `bar.widgets`, `weather.hideCity`, `matugenPath`, `controlCenter.layout`, `lock`). If `config.json` is missing or omits optional keys, `dashq` falls back to its built-in defaults.

To bind the built-in lockscreen in your compositor or idle daemon (`swayidle`, `hypridle`, etc.), run `dashq-lock` (or `dashq lock` on NixOS).

### Running Locally (Nix)

```bash
# Run directly with Nix
nix run .

# Or enter the development shell
nix develop
```

## Credits

- **[dux-shell](https://github.com/duxlabs-dev/dux-shell)** — Credit for the visual design, looks, and feature inspiration.
