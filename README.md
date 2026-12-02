# cloudflare-warp-gui (Warpman)

A fast, keyboard-driven desktop GUI manager for Cloudflare WARP (`warp-cli` / `warp-svc`) on Linux, built with Qt 6 and QML.

> Package name: `cloudflare-warp-gui` · Application binary: `warpman`

## Features
- Connect, disconnect, and toggle Cloudflare WARP
- Real-time connection status, asynchronous transition handling, and `warp-svc` daemon monitoring
- Mode selection (`warp`, `doh`, `warp+doh`, `dot`, `warp+dot`, `proxy`, `tunnel_only`)
- Client registration and `warp-taskbar` autostart suppression controls
- System tray integration and desktop notifications
- Live Omarchy / Hyprland system theming with WCAG AA contrast and dynamic UI zooming
- Keyboard-driven navigation and shortcuts overlay (`?`)
- Cross-distribution packaging support (Arch, Debian, Ubuntu, Fedora, RHEL, openSUSE)

## Dependencies
- **Runtime**: Qt 6 (`Qt6Core`, `Qt6Gui`, `Qt6Qml`, `Qt6Quick`, `Qt6QuickControls2`, `Qt6DBus`, `Qt6Widgets`), `cloudflare-warp` (`warp-cli` / `warp-svc`)
- **Build**: C++17 compiler (`g++`), `make`, `qmake6`, Qt 6 base and declarative development headers

## Building
```bash
./bin/build
```

## Running Tests
```bash
./bin/test
```

## Cross-Distribution Installation

`cloudflare-warp-gui` provides packaging and installation support across major Linux distributions:

### Automatic / Universal Installer
Run the universal installer on any Linux distribution:
```bash
./bin/install
```
The installer detects your distribution and builds/installs the native package format (or installs to `/usr/local` if no supported package manager is found).

### Distribution Packages

#### 1. Arch Linux / Omarchy / Manjaro / EndeavourOS
- **Build & Install Package**:
  ```bash
  cd pkgbuild && makepkg -fsi
  ```
- **Cloudflare WARP Client (AUR)**:
  `yay -S cloudflare-warp-bin` or `paru -S cloudflare-warp-bin`

#### 2. Debian / Ubuntu / Linux Mint / Pop!_OS
- **Build Debian Package (`.deb`)**:
  ```bash
  ./debian/build-deb.sh
  sudo dpkg -i build/cloudflare-warp-gui_*.deb
  # or: sudo apt install -y ./build/cloudflare-warp-gui_*.deb
  ```
- **Debhelper / `dpkg-buildpackage`**:
  ```bash
  dpkg-buildpackage -us -uc -b
  ```
- **Cloudflare WARP Client**:
  `sudo apt-get install cloudflare-warp`

#### 3. Fedora / Red Hat Enterprise Linux / CentOS / Rocky Linux / AlmaLinux
- **Build RPM Package (`.rpm`)**:
  ```bash
  ./rpm/build-rpm.sh
  sudo dnf install build/rpmbuild/RPMS/*/*.rpm
  ```
- **Cloudflare WARP Client**:
  `sudo dnf install cloudflare-warp`

#### 4. openSUSE / SUSE
- **Build RPM Package (`.rpm`)**:
  ```bash
  ./rpm/build-rpm.sh
  sudo zypper install build/rpmbuild/RPMS/*/*.rpm
  ```
- **Cloudflare WARP Client**:
  `sudo zypper install cloudflare-warp`

## Permissions & Polkit Rules
All package configurations install `10-warpman.rules` to `/usr/share/polkit-1/rules.d/` so that members of the `wheel`, `sudo`, or `admin` groups can manage the `warp-svc` background daemon without repeated password prompts.

## Keyboard Shortcuts
- `Space` — Toggle WARP connection
- `C` — Connect to tunnel
- `D` — Disconnect tunnel
- `R` — Refresh daemon status
- `Ctrl +` / `Ctrl -` / `Ctrl 0` — Zoom UI text size / reset
- `?` — Show / hide shortcuts help
- `Q` — Quit / close to tray
- `Esc` — Close active dialog

## License
Licensed under the [MIT License](LICENSE).
