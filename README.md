# dashq

`dashq` is a lightweight, modular desktop shell and status bar suite built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Designed for Wayland dynamic tiling setups (MangoWM / Niri) on NixOS, it provides declarative configuration, instant hot-reloading, live Matugen theming, and tight desktop widget integration without the bulk.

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
- **Declarative NixOS / Home Manager Integration**: Provided as a Nix flake with a `homeModules.dashq` module, `config.json` generation, and optional `systemd` user service.
- **IPC Support**: Toggle bar popups programmatically via Quickshell's `popup` IPC handler.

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

### Running Locally

```bash
# Run directly with Nix
nix run .

# Or enter the development shell
nix develop
```

## Credits

- **[dux-shell](https://github.com/duxlabs-dev/dux-shell)** — Credit for the visual design, looks, and feature inspiration.
