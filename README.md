# cloudflare-warp-gui (Warpman)

A fast, keyboard-driven desktop GUI manager for Cloudflare WARP (`warp-cli` / `warp-svc`) on Linux, built with Qt 6 and QML.

> **Package name:** `cloudflare-warp-gui` · **Binary:** `warpman`

## Features
- Connect, disconnect, and toggle Cloudflare WARP
- Real-time connection status, asynchronous transition handling, and `warp-svc` daemon monitoring
- Mode selection (`warp`, `doh`, `warp+doh`, `dot`, `warp+dot`, `proxy`, `tunnel_only`)
- Client registration and `warp-taskbar` autostart suppression controls
- System tray integration and desktop notifications
- Live Omarchy / Hyprland system theming with WCAG AA contrast and dynamic UI zooming
- Keyboard-driven navigation and shortcuts overlay (`?`)
- Cross-distribution packaging support (Arch, Debian, Ubuntu, Linux Mint, Fedora, RHEL, openSUSE)

---

## Easy Install (All Distributions)

`./bin/install` automatically detects your distribution, installs any missing Qt 6 build/runtime dependencies, builds `warpman`, creates the native package (`.pkg.tar.zst`, `.deb`, or `.rpm`), and installs it.

### 1. Debian / Ubuntu / Linux Mint / Pop!_OS
Install `git` (if not already installed), clone the repo, and run `./bin/install`:
```bash
sudo apt-get update && sudo apt-get install -y git
git clone https://github.com/gskumar-lab/warp-gui.git
cd warp-gui
./bin/install
```

`./bin/install` will automatically install the required Qt 6 development and QML runtime packages (`g++`, `make`, `qmake6`, `qt6-base-dev`, `qt6-declarative-dev`, `qml6-module-qtquick`, `qml6-module-qtquick-window`, `qml6-module-qtquick-controls`, `qml6-module-qtquick-layouts`, `qml6-module-qtquick-templates`, `qml6-module-qtqml-models`, `qml6-module-qtqml-workerscript`, `qml6-module-qt-labs-platform`, `libxkbcommon-dev`) before building and installing the `.deb` package.

> **Note:** Installing `qmake6` alone is not sufficient — `qt6-base-dev` (provides `core`, `gui`, `dbus`, `widgets`) and `qt6-declarative-dev` (provides `qml`, `quick`, `quickcontrols2`) are both required to avoid `Project ERROR: Unknown module(s) in QT` errors.

- **Install Cloudflare WARP client** (requires [Cloudflare's Linux repository](https://pkg.cloudflareclient.com/)):
  ```bash
  sudo apt-get install -y cloudflare-warp
  ```
<details>
<summary>Manual dependency install & .deb build</summary>

```bash
sudo apt-get update
sudo apt-get install -y \
  git g++ make qmake6 qt6-base-dev qt6-declarative-dev \
  qml6-module-qtquick qml6-module-qtquick-window \
  qml6-module-qtquick-controls qml6-module-qtquick-layouts \
  qml6-module-qtquick-templates qml6-module-qtqml-models \
  qml6-module-qtqml-workerscript qml6-module-qt-labs-platform \
  libxkbcommon-dev

./debian/build-deb.sh
sudo apt install -y ./build/cloudflare-warp-gui_*.deb
# Or using debhelper: dpkg-buildpackage -us -uc -b
```
</details>

### 2. Arch Linux / Omarchy / Manjaro / EndeavourOS
```bash
sudo pacman -S --needed git base-devel
git clone https://github.com/gskumar-lab/warp-gui.git
cd warp-gui
./bin/install
```
- **Install Cloudflare WARP client (AUR)**:
  ```bash
  yay -S cloudflare-warp-bin
  # or: paru -S cloudflare-warp-bin
  ```
<details>
<summary>Manual dependency install & makepkg build</summary>

```bash
sudo pacman -S --needed base-devel qt6-base qt6-declarative qt6-wayland xdg-desktop-portal
cd pkgbuild && makepkg -fsi
```
</details>

### 3. Fedora / RHEL / CentOS / Rocky Linux / AlmaLinux
```bash
sudo dnf install -y git
git clone https://github.com/gskumar-lab/warp-gui.git
cd warp-gui
./bin/install
```
- **Install Cloudflare WARP client** (requires [Cloudflare's Linux repository](https://pkg.cloudflareclient.com/)):
  ```bash
  sudo dnf install -y cloudflare-warp
  ```
<details>
<summary>Manual dependency install & .rpm build</summary>

```bash
sudo dnf install -y gcc-c++ make rpm-build qt6-qtbase-devel qt6-qtdeclarative-devel
./rpm/build-rpm.sh
sudo dnf install -y build/rpmbuild/RPMS/*/*.rpm
```
</details>

### 4. openSUSE / SUSE
```bash
sudo zypper install -y git
git clone https://github.com/gskumar-lab/warp-gui.git
cd warp-gui
./bin/install
```
- **Install Cloudflare WARP client**:
  ```bash
  sudo zypper install cloudflare-warp
  ```
<details>
<summary>Manual dependency install & .rpm build</summary>

```bash
sudo zypper install -y gcc-c++ make rpm-build qt6-base-devel qt6-declarative-devel
./rpm/build-rpm.sh
sudo zypper install build/rpmbuild/RPMS/*/*.rpm
```
</details>

---

## Launching
Launch **Cloudflare WARP Manager** from your application menu, or run:
```bash
warpman
```

## Development: Build & Test
```bash
./bin/build   # Builds build/warpman
./bin/test    # Runs unit and QML offscreen tests
```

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
