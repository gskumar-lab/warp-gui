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
- Cross-distribution packaging support (Arch, Debian, Ubuntu, Fedora, RHEL, openSUSE)

---

## Easy Install (All Distributions)

Every distribution needs **Qt 6** (build + QML runtime) and the **Cloudflare WARP client** (`cloudflare-warp` / `warp-cli`). Once dependencies are installed, clone this repository and run the universal installer `./bin/install`:

```bash
git clone https://github.com/gskumar-lab/warp-gui.git
cd warp-gui
./bin/install
```

`./bin/install` builds `warpman`, detects your distribution, builds the native package (`.pkg.tar.zst`, `.deb`, or `.rpm`), and installs it (falling back to `/usr/local` on other distributions).

### 1. Arch Linux / Omarchy / Manjaro / EndeavourOS
1. **Install build and runtime dependencies**:
   ```bash
   sudo pacman -S --needed base-devel qt6-base qt6-declarative qt6-wayland xdg-desktop-portal
   ```
2. **Install Cloudflare WARP client (AUR)**:
   ```bash
   yay -S cloudflare-warp-bin
   # or: paru -S cloudflare-warp-bin
   ```
3. **Build and install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
   ```
   <details>
   <summary>Manual package build with makepkg</summary>

   ```bash
   cd pkgbuild && makepkg -fsi
   ```
   </details>

### 2. Debian / Ubuntu / Linux Mint / Pop!_OS
1. **Install build and runtime dependencies**:
   ```bash
   sudo apt-get update
   sudo apt-get install -y \
     g++ make qmake6 qt6-base-dev qt6-declarative-dev \
     qml6-module-qtquick qml6-module-qtquick-controls \
     qml6-module-qtquick-layouts qml6-module-qtquick-templates \
     libgl1-mesa-dev libxkbcommon-dev
   ```
2. **Install Cloudflare WARP client** (requires [Cloudflare's Linux repository](https://pkg.cloudflareclient.com/)):
   ```bash
   sudo apt-get install -y cloudflare-warp
   ```
3. **Build and install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
   ```
   <details>
   <summary>Manual .deb build options</summary>

   ```bash
   # Option A: Build helper script
   ./debian/build-deb.sh
   sudo apt install -y ./build/cloudflare-warp-gui_*.deb

   # Option B: Debhelper / dpkg-buildpackage (requires debhelper)
   dpkg-buildpackage -us -uc -b
   ```
   </details>

### 3. Fedora / RHEL / CentOS / Rocky Linux / AlmaLinux
1. **Install build and runtime dependencies**:
   ```bash
   sudo dnf install -y gcc-c++ make rpm-build qt6-qtbase-devel qt6-qtdeclarative-devel
   ```
2. **Install Cloudflare WARP client** (requires [Cloudflare's Linux repository](https://pkg.cloudflareclient.com/)):
   ```bash
   sudo dnf install -y cloudflare-warp
   ```
3. **Build and install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
   ```
   <details>
   <summary>Manual .rpm build</summary>

   ```bash
   ./rpm/build-rpm.sh
   sudo dnf install -y build/rpmbuild/RPMS/*/*.rpm
   ```
   </details>

### 4. openSUSE / SUSE
1. **Install build and runtime dependencies** (Qt 6 Base & Declarative devel + QML modules, C++17 compiler, `make`, and `rpm-build`):
   ```bash
   sudo zypper install -y gcc-c++ make rpm-build qt6-base-devel qt6-declarative-devel
   ```
2. **Install Cloudflare WARP client**:
   ```bash
   sudo zypper install cloudflare-warp
   ```
3. **Build and install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./rpm/build-rpm.sh
   sudo zypper install build/rpmbuild/RPMS/*/*.rpm
   ```
   *(Or run `./bin/install` to install directly into `/usr/local`.)*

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
All package configurations install `10-warpman.rules` to `/usr/share/polkit-1/rules.d/` so members of the `wheel`, `sudo`, or `admin` groups can manage the `warp-svc` background daemon without repeated password prompts.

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
