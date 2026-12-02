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

Both the **Cloudflare WARP client** (`cloudflare-warp` / `warp-cli`) and **`cloudflare-warp-gui`** are needed. `./bin/install` automatically detects your distribution, installs any missing Qt 6 build/runtime dependencies, builds `warpman`, creates the native package (`.pkg.tar.zst`, `.deb`, or `.rpm`), and installs it.

> **Tip (Headless WARP flavor):** Per [pkg.cloudflareclient.com](https://pkg.cloudflareclient.com/), starting with WARP `2026.9` you can install `cloudflare-mesh` instead of `cloudflare-warp` if you want only `warp-svc` + `warp-cli` without Cloudflare's built-in taskbar GUI.

### 1. Debian / Ubuntu / Linux Mint / Pop!_OS
1. **Install the Cloudflare WARP client** (via [pkg.cloudflareclient.com](https://pkg.cloudflareclient.com/)):
   ```bash
   sudo apt-get update && sudo apt-get install -y curl gpg lsb-release git

   # Add Cloudflare GPG key
   curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg | sudo gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg

   # Add Cloudflare repository (uses UBUNTU_CODENAME on Mint/derivatives, VERSION_CODENAME on Ubuntu/Debian)
   CODENAME=$(. /etc/os-release && echo "${UBUNTU_CODENAME:-${VERSION_CODENAME:-$(lsb_release -cs)}}")
   echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ ${CODENAME} main" \
     | sudo tee /etc/apt/sources.list.d/cloudflare-client.list

   # Install Cloudflare WARP (or cloudflare-mesh for headless daemon + CLI only)
   sudo apt-get update && sudo apt-get install -y cloudflare-warp
   ```
   *(Supported upstream releases on `pkg.cloudflareclient.com`: Ubuntu `noble` 24.04, `jammy` 22.04, `resolute` 26.04; Debian `bookworm` 12, `trixie` 13.)*

2. **Install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
   ```
   `./bin/install` automatically installs the required Qt 6 development and QML runtime packages (`g++`, `make`, `qmake6`, `qt6-base-dev`, `qt6-declarative-dev`, `qml6-module-qtquick`, `qml6-module-qtquick-window`, `qml6-module-qtquick-controls`, `qml6-module-qtquick-layouts`, `qml6-module-qtquick-templates`, `qml6-module-qtqml-models`, `qml6-module-qtqml-workerscript`, `qml6-module-qt-labs-platform`, `libxkbcommon-dev`) before building and installing the `.deb` package.

   > **Note:** Installing `qmake6` alone is not sufficient — `qt6-base-dev` (provides `core`, `gui`, `dbus`, `widgets`) and `qt6-declarative-dev` (provides `qml`, `quick`, `quickcontrols2`) are both required to avoid `Project ERROR: Unknown module(s) in QT` errors.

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
1. **Install the Cloudflare WARP client (AUR)**:
   ```bash
   yay -S cloudflare-warp-bin
   # or: paru -S cloudflare-warp-bin
   ```
2. **Install `cloudflare-warp-gui`**:
   ```bash
   sudo pacman -S --needed git base-devel
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
   ```
<details>
<summary>Manual dependency install & makepkg build</summary>

```bash
sudo pacman -S --needed base-devel qt6-base qt6-declarative qt6-wayland xdg-desktop-portal
cd pkgbuild && makepkg -fsi
```
</details>

### 3. Fedora / RHEL / CentOS / Rocky Linux / AlmaLinux
1. **Install the Cloudflare WARP client** (via [pkg.cloudflareclient.com](https://pkg.cloudflareclient.com/)):
   ```bash
   sudo dnf install -y curl git

   # Import Cloudflare GPG key
   sudo rpm -e 'gpg-pubkey(4fa1c3ba-61abda35)' 2>/dev/null || true
   sudo rpm --import https://pkg.cloudflareclient.com/pubkey.gpg

   # Add Cloudflare repository
   repo_file="$(mktemp)"
   curl -fsSL https://pkg.cloudflareclient.com/cloudflare-warp-ascii.repo --output "$repo_file" \
     && sudo install -m 0644 "$repo_file" /etc/yum.repos.d/cloudflare-warp.repo
   rm -f "$repo_file"

   # Install Cloudflare WARP (or cloudflare-mesh for headless daemon + CLI only)
   sudo dnf update && sudo dnf install -y cloudflare-warp
   ```
   *(Note: On RHEL 9+, installing `cloudflare-warp` requires the EPEL repository; `cloudflare-mesh` does not require EPEL.)*

2. **Install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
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
1. **Install `git` and the Cloudflare WARP client**:
   ```bash
   sudo zypper install -y git curl
   sudo rpm --import https://pkg.cloudflareclient.com/pubkey.gpg
   sudo zypper addrepo -f https://pkg.cloudflareclient.com/rpm cloudflare-warp
   sudo zypper refresh && sudo zypper install cloudflare-warp
   ```
2. **Install `cloudflare-warp-gui`**:
   ```bash
   git clone https://github.com/gskumar-lab/warp-gui.git
   cd warp-gui
   ./bin/install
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

## Post-Installation (Mandatory): Register Cloudflare WARP

After installing `cloudflare-warp` (or `cloudflare-mesh`), you **must** register the client once before connecting:

1. Ensure the background daemon is running (required on Arch Linux and if not auto-started):
   ```bash
   sudo systemctl enable --now warp-svc
   ```
2. Register the client and enter **`Y`** when prompted to accept the Terms of Service:
   ```bash
   warp-cli registration new
   ```
   Or non-interactively:
   ```bash
   printf 'Y\n' | warp-cli registration new
   ```

> `./bin/install` will also run this registration automatically if `warp-cli` and `warp-svc` are already present and active on your system.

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
