# Warpman

A fast, keyboard-driven desktop manager for Cloudflare WARP on Linux.

## Features
- Connect, disconnect, and toggle WARP
- Real-time connection status and daemon monitoring
- Mode selection (warp, doh, warp+doh, dot, warp+dot, proxy, tunnel_only)
- Registration management
- Desktop notifications and keyboard shortcuts
- Turnkey Omarchy system theming with WCAG AA compliance and dynamic zooming
- Cross-distribution packaging support (Arch, Debian, Ubuntu, Fedora, RHEL, openSUSE)

## Building
```bash
./bin/build
```

## Running Tests
```bash
./bin/test
```

## Cross-Distribution Installation

Warpman provides full packaging and installation support across major Linux distributions:

### Automatic / Universal Installer
Run the universal installer on any Linux distribution:
```bash
./bin/install
```
The installer automatically detects your distribution and builds/installs the native package format (or installs to `/usr/local` if no supported package manager is found).

### Distribution Packages

#### 1. Arch Linux / Omarchy / Manjaro / EndeavourOS
- **Build & Install Package**:
  ```bash
  cd pkgbuild && makepkg -fsi
  ```
- **AUR Package for Cloudflare WARP**:
  `yay -S cloudflare-warp-bin` or `paru -S cloudflare-warp-bin`

#### 2. Debian / Ubuntu / Linux Mint / Pop!_OS
- **Build Debian Package (.deb)**:
  ```bash
  ./debian/build-deb.sh
  sudo dpkg -i build/warpman_*.deb
  # or: sudo apt install -y ./build/warpman_*.deb
  ```
- **Debhelper / dpkg-buildpackage**:
  ```bash
  dpkg-buildpackage -us -uc -b
  ```
- **Cloudflare WARP Client**:
  `sudo apt-get install cloudflare-warp`

#### 3. Fedora / Red Hat Enterprise Linux / CentOS / Rocky Linux / AlmaLinux
- **Build RPM Package (.rpm)**:
  ```bash
  ./rpm/build-rpm.sh
  sudo dnf install build/rpmbuild/RPMS/*/*.rpm
  ```
- **Cloudflare WARP Client**:
  `sudo dnf install cloudflare-warp`

#### 4. openSUSE / SUSE
- **Build RPM**:
  ```bash
  ./rpm/build-rpm.sh
  sudo zypper install build/rpmbuild/RPMS/*/*.rpm
  ```
- **Cloudflare WARP Client**:
  `sudo zypper install cloudflare-warp`

### Permissions & Polkit Rules
All package configurations install `10-warpman.rules` to `/usr/share/polkit-1/rules.d/` so that members of the `wheel`, `sudo`, or `admin` groups can control the `warp-svc` background daemon without repeated password prompts.
