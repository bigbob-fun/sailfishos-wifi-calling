#!/bin/bash
# fake phone: isolated folders (/run, /system/bin, /sys), own process list, no network, fake tools first in PATH
# 6 independent groups at the same time: A Wi-Fi changes, B radio and country, C stops and refusals, D calls, E settings, F icon
set -u; here="$(cd "$(dirname "$0")/.." && pwd)"
one(){ timeout 58 bwrap --unshare-all --die-with-parent --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/sbin /sbin --symlink usr/lib /lib --symlink usr/lib64 /lib64 --proc /proc --dev /dev \
  --tmpfs /run --tmpfs /tmp --tmpfs /system/bin --tmpfs /t --tmpfs /sys/class/net/wlan0 --dir /etc --ro-bind "${here}/service" /src --ro-bind "${here}/tests" /test --ro-bind "${here}/tests/test.conf" /etc/wifi-calling.conf \
  --setenv PATH /test/fake:/usr/bin:/usr/sbin --setenv WFC_TICK "$([ "$1" = D ] && echo 6 || echo 1)" --setenv WFC_CALL_TICK 0.5 --setenv WFC_SETTLE 0.3 --setenv WFC_IMS_WAIT 5 \
  bash -c 'ln -s /test/fake/logcat /system/bin/logcat; python3 -c "import socket,os; os.makedirs(\"/run/user/100000/dbus\"); socket.socket(socket.AF_UNIX).bind(\"/run/user/100000/dbus/user_bus_socket\")"; echo 02:00:00:00:00:01 > /sys/class/net/wlan0/address; echo 1500 > /sys/class/net/wlan0/mtu; exec bash /test/scenarios.sh "$1"' fake "$1"; }
out="$(mktemp -d)"; for g in A B C D E F G; do one "$g" 2>&1 | tee "${out}/$g" | sed -u "s/^/[$g] /" & done; wait
[ "$(cat "${out}"/? | grep -cE '^RESULT [0-9]+ OK, 0 KO$')" = 7 ] && echo 'ALL GROUPS OK' || { echo 'FAILED'; exit 1; }
