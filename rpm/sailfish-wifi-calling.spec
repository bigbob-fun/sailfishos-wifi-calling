Name:       sailfish-wifi-calling
Summary:    Wi-Fi calling on the Jolla Phone 2026 (MediaTek MT6858)
Version:    0.3.0
Release:    1
License:    BSD-3-Clause
BuildArch:  noarch
Source0:    daemon
Source1:    wifi-calling
Source2:    wifi-calling.service
Source3:    icon-status-wifi-calling.png
Source4:    patch.json
Source5:    unified_diff.patch
Source6:    modem-reset
Source7:    icon-status-wifi-calling-off.png
Source8:    wifi-calling-restart.qml
Requires:   libgbinder-tools
Requires:   iw
Requires:   glibc-common
Requires:   iproute
Requires:   dbus
Requires:   systemd
Requires:   python3-base
Requires:   libsailfishapp-launcher
Requires:   dconf
Requires:   mobile-broadband-provider-info
URL:        https://github.com/bigbob-fun/sailfishos-wifi-calling

%description
Tells the MediaTek modem about the connected Wi-Fi network, as Android's own
service does, so that the modem opens its tunnel to the mobile operator and
calls go through Wi-Fi. Needs an oFono binder plugin that allows the IMS
connection over Wi-Fi. Nothing is sent before "wifi-calling setup" and "wifi-calling on".

%install
install -D -m 755 %{SOURCE0} %{buildroot}/usr/libexec/wifi-calling/daemon
install -D -m 755 %{SOURCE1} %{buildroot}/usr/bin/wifi-calling
install -D -m 644 %{SOURCE2} %{buildroot}/usr/lib/systemd/system/wifi-calling.service
install -D -m 644 %{SOURCE3} %{buildroot}/usr/share/sailfish-wifi-calling/icon-status-wifi-calling.png
install -D -m 755 %{SOURCE6} %{buildroot}/usr/libexec/wifi-calling/modem-reset
install -D -m 644 %{SOURCE7} %{buildroot}/usr/share/sailfish-wifi-calling/icon-status-wifi-calling-off.png
install -D -m 644 %{SOURCE8} %{buildroot}/usr/share/wifi-calling-restart/qml/wifi-calling-restart.qml
install -D -m 644 %{SOURCE4} %{buildroot}/usr/share/patchmanager/patches/bigbob.fun-wifi-calling/patch.json
install -D -m 644 %{SOURCE5} %{buildroot}/usr/share/patchmanager/patches/bigbob.fun-wifi-calling/unified_diff.patch

%post
systemctl daemon-reload || :
systemctl try-restart wifi-calling.service || :

%preun
if [ "$1" = 0 ]; then
  systemctl disable --now wifi-calling.service || :
fi

%postun
systemctl daemon-reload || :
if [ "$1" = 0 ]; then
  rm -rf /var/lib/wifi-calling
fi

%files
/usr/share/sailfish-wifi-calling
/usr/share/wifi-calling-restart
/usr/share/patchmanager/patches/bigbob.fun-wifi-calling
/usr/libexec/wifi-calling
/usr/bin/wifi-calling
/usr/lib/systemd/system/wifi-calling.service
%ghost %config(noreplace) /etc/wifi-calling.conf

%changelog
* Fri Jan 01 2027 BigBob <bigbob.fun@gmail.com> - 0.3.0-1
- Repair: when the modem refuses every move to Wi-Fi, the daemon announces the Wi-Fi again, then restarts the modem alone. Never during a call, only where Wi-Fi calling already worked, and not if oFono may not know the SIM PIN.
- If that is not enough, a window proposes a restart of the phone, once.
- The icon blinks during the negotiation, is steady when active, crossed and blinking during the repair, crossed when it failed.
- New command: wifi-calling repair.
- A Wi-Fi event cut in two by a time limit could delay the announcement by up to 5 minutes.
- A slow start of an event monitor could leave the service deaf to Wi-Fi changes.

* Thu Dec 31 2026 BigBob <bigbob.fun@gmail.com> - 0.2.3-1
- Self-heal: when the Wi-Fi is announced and the signal is good but the modem stays on the mobile network (a failed ePDG hand-over, seen in the field after leaving and returning to the Wi-Fi), the daemon announces the Wi-Fi again by itself, exactly as a service restart would, instead of waiting for the user to notice and restart it.
- The re-announcement is held back during a call and when the Wi-Fi is too weak, so the modem's own fall-back to mobile is never fought.

* Wed Dec 30 2026 BigBob <bigbob.fun@gmail.com> - 0.2.2-1
- Runs on the stock BusyBox shell: bash is no longer needed (shebang /bin/sh, no bashisms).
- Drop the dependency on bash.
- Stop the Wi-Fi and D-Bus monitors cleanly on exit, so no helper process is left behind across restarts.

* Mon Dec 29 2026 BigBob <bigbob.fun@gmail.com> - 0.2.1-1
- "wifi-calling setup" now works with or without the timeout command (missing on the base system).
