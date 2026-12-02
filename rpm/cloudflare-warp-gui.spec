Name:           cloudflare-warp-gui
Version:        1.1.5
Release:        1%{?dist}
Summary:        Desktop manager for Cloudflare WARP

License:        MIT
URL:            https://github.com/gskumar-lab/warp-gui
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  gcc-c++
BuildRequires:  make
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel

Requires:       qt6-qtbase
Requires:       qt6-qtdeclarative
Requires:       cloudflare-warp
Provides:       warpman = %{version}-%{release}
Obsoletes:      warpman < %{version}-%{release}

%description
A fast, keyboard-driven desktop manager for Cloudflare WARP on Linux.
Supports connecting, disconnecting, switching modes, and managing
the background daemon.

%prep
%setup -q

%build
mkdir -p build
cd build
qmake6 ../warpman.pro PREFIX=%{_prefix}
%make_build

%install
rm -rf $RPM_BUILD_ROOT
install -Dm755 build/warpman %{buildroot}%{_bindir}/warpman
install -Dm644 pkgbuild/warpman.desktop %{buildroot}%{_datadir}/applications/warpman.desktop
install -Dm644 pkgbuild/warpman.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/warpman.svg
install -Dm644 pkgbuild/10-warpman.rules %{buildroot}%{_datadir}/polkit-1/rules.d/10-warpman.rules

%files
%license LICENSE
%doc README.md
%{_bindir}/warpman
%{_datadir}/applications/warpman.desktop
%{_datadir}/icons/hicolor/scalable/apps/warpman.svg
%{_datadir}/polkit-1/rules.d/10-warpman.rules

%changelog
* Wed Dec 02 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.1.5-1
- Rename Linux packages to cloudflare-warp-gui and add GitHub Actions CI
- Auto-install Qt 6 dependencies and complete QML runtime modules in bin/install
- Remove Qt 6.5+ Material.roundedScale property for Qt 6.2/6.4 compatibility
- Document official pkg.cloudflareclient.com setup and add interactive warp-cli registration in bin/install

* Fri Nov 27 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.1.4-1
- Permanently suppress warp-taskbar autostart and restart loops via user unit masking
- Eliminate multiple redundant elevation prompts by removing pkexec on user-level services
- Add live taskbar autostart detection (isTaskbarEnabled) and interactive toggle controls
- Add clean unprivileged 'Quit Warpman' tray action alongside full daemon shutdown

* Thu Nov 26 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.1.3-1
- Include warp-taskbar user service and process in service stopping and shutdown
- Integrate turnkey Omarchy theming design system from ~/Work/theming
- Add live palette synchronization, WCAG contrast, and universal font zooming

* Thu Nov 26 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.1.2-1
- Fix connection state transition flickering between 'Waiting' and 'Connect'
- Add QElapsedTimer transition grace period to prevent daemon IPC handshake race condition
- Accelerated 300ms polling during active tunnel negotiation and teardown

* Thu Nov 26 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.1.1-1
- Simplify primary toggle button: show clean text ('Connect', 'Disconnect', or 'Waiting')
- Move detailed dynamic connection status and pulsing dot below the button
- Update Backend::buttonText() to return concise 'Waiting' state during transitions

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.1.0-1
- Add intermediate state indicator and text to primary button ('Connecting...', 'Disconnecting...')
- Add breathing pulse animation and descriptive subtitles to Connection Status Banner
- Add asynchronous transition state handling in Backend with accelerated polling
- Update Mode Card and Tray menu to reflect live intermediate connection states

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.9-1
- Fix sudoGateDialog dismissal: restore reactive visibility synchronization
- Add click-away backdrop dismissal and explicit close button to Sudo Gate modal
- Handle return status of authenticateSudo and requestPolkitAuthorization to close modal

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.8-1
- Add native Polkit system dialog authorization option
- Fix QProcess buffer flushing and pipe closure timing in sudo authentication
- Provide detailed authentication error feedback in the elevation dialog
- Refine startup sequence so active service does not block on Sudo Gate

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.7-1
- Fix repeated privilege prompts by holding in-memory session credentials and using sudo -S runner
- Auto-install updated Polkit rule covering unit management and unit-file enablement for warp-svc

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.6-1
- Add Sudo Gate with background keep-alive holding session credentials
- Optimize desktop notifications with in-place updates and expire timeouts

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.5-1
- Window close and Q keybind hide to tray when minimize-to-tray is enabled
- Remove redundant startup privilege prompt and optimize polkit caching
- Add polkit rule for warp-svc

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.4-1
- Fix SystemTrayIcon menu assignment and enable widgets module
- Add automated offscreen QML test

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.3-1
- Add pre-service check for warp-cli with installation prompt
- Add minimize-to-tray support
- Disable all services automatically on full exit

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.2-1
- Add startup elevation, service, and registration prompts
- Add dedicated current mode status card

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.1-1
- Bump version to 1.0.1

* Wed Nov 25 2026 SanthoshKumar G <gskumar25792@gmail.com> - 1.0.0-1
- Initial release for Fedora/RHEL
