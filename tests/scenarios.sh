#!/bin/bash
# runs inside the fake phone (see run.sh)
ok=0; ko=0; t(){ if eval "$2"; then ok=$((ok+1)); echo "  OK   $1"; else ko=$((ko+1)); echo "  KO   $1"; echo "       calls: $(tr '\n' ';' </t/calls | cut -c1-600)"; tail -3 /t/log; fi; }
set_(){ echo "$2" > "/t/$1"; }; ev(){ echo "   string \"$1\"" >> /t/events; }; ipev(){ echo "9: wlan0 inet x" >> /t/ipevents; }
n(){ grep -cE "$1" /t/calls; }; new(){ : > /t/calls; }; last(){ tail -1 /t/log; }
start(){ cat /t/log >> /t/alllog 2>/dev/null; : > /t/log; /src/daemon >>/t/log 2>&1 & P=$!; }
until_(){ local i; for i in $(seq 150); do eval "$1" && return 0; sleep 0.1; done; return 1; }
quiet(){ sleep 2.2; }
term(){ kill -TERM "$P"; local i; for i in $(seq 80); do kill -0 "$P" 2>/dev/null || return 0; sleep 0.1; done; return 1; }
sleep 1000 & R1=$!; sleep 1001 & R2=$!
set_ online true; set_ ims true; set_ sim 20815; set_ mcc 208; set_ wifi online; set_ ap 02:00:00:00:00:aa; set_ rssi -60; set_ ip 192.0.2.7; set_ radio $R1; : >/t/events; : >/t/ipevents; : >/t/fw; new
group_A(){
start; until_ '[ "$(n "^43 1 1")" = 1 ]'; quiet
t "start: complete announcement, once" '[ "$(n "^53 .*u 1 6 1")" = 1 ] && [ "$(n "^52 ")" = 1 ] && [ "$(n "^54 ")" = 1 ] && [ "$(n "^41 1 0 1 0 1 1 1$")" = 1 ] && [ "$(n "^49 ")" = 1 ] && [ "$(n "^56 -60 60 1")" = 1 ] && [ "$(wc -l </t/calls)" = 11 ]'
t "association: state is 1, never 2, name in hexadecimal" 'grep -qE "^52 \[ \"wlan0\"u \"1\"u \"54652073""74c3a9\"u \"02:00:00:00:00:AA\"u \"1500\"u \"02:00:00:00:00:01\"u \"1\"u \"802.11n\"u \] 1$" /t/calls'
t "addresses: stable IPv6 kept, temporary one ignored, 2 DNS (quoted as in the successful call)" 'grep -qF "54 [ \"wlan0\"u \"192.0.2.7\"u \"2001:db8::7\"u \"24\"u \"64\"u \"192.0.2.1\"u \"fe80::1\"u \"2\"u \"\"192.0.2.53\",\"2001:db8::53\"\"u ] 1" /t/calls'
t "relay links in place" '[ -L /system/bin/iptables ] && [ -L /system/bin/ip6tables ] && grep -q "iptables -w -I INPUT 1 -j oem_in" /t/fw'
new; ev State; ipev; quiet; t "event without change: nothing sent" '[ ! -s /t/calls ]'
set_ rssi -61; quiet; t "level changed by 1 dB: nothing sent" '[ ! -s /t/calls ]'
set_ rssi -80; until_ '[ -s /t/calls ]'; t "level changed a lot: only the level" '[ "$(cat /t/calls)" = "56 -80 60 1" ]'
new; set_ ap 02:00:00:00:00:bb; until_ '[ "$(n "^49")" = 1 ]'; t "other access point without event: sent again" 'grep -q "00:BB" /t/calls && [ "$(n "^41")" = 0 ]'
new; set_ ip 192.0.2.8; ipev; until_ '[ "$(n "^49")" = 1 ]'; t "new address: sent again" 'grep -qF "192.0.2.8" /t/calls'
new; set_ wifi ready; ev State; quiet; t "online check failed (ready): still announced" '[ ! -s /t/calls ]'
new; set_ wifi idle; ev State; until_ '[ "$(n "^54")" = 1 ]'; quiet; t "Wi-Fi lost: only the network withdrawn, calls setting untouched" '[ "$(wc -l </t/calls)" = 2 ] && grep -q "^52 \[ \"wlan0\"u \"0\"u" /t/calls && [ "$(last)" = "no usable Wi-Fi" ]'
new; quiet; quiet; t "no Wi-Fi: silent" '[ ! -s /t/calls ]'
set_ wifi ready; ev State; quiet; t "captive network (ready, not online): not announced" '[ ! -s /t/calls ]'
set_ wifi online; ev State; until_ '[ "$(n "^49")" = 1 ]'; t "Wi-Fi back: announced again" '[ "$(n "^52 .*\"1\"u \"5465")" = 1 ]'
term; }
group_B(){ start; until_ '[ "$(n "^43 1 1")" = 1 ]'; quiet
new; set_ online false; ev Online; quiet; t "airplane mode: nothing sent" '[ ! -s /t/calls ] && [ "$(last)" = "mobile radio off" ]'
set_ ims false; set_ online true; ev Online; sleep 1.5; a="$(n .)"; set_ ims true; until_ '[ "$(n "^43 1 1")" = 1 ]'; t "radio back: waits for the operator, then everything again" '[ "$a" = 0 ] && [ "$(n "^41 1 0 1")" = 1 ]'
new; set_ radio $R2; kill $R1; wait $R1 2>/dev/null; until_ '[ "$(n "^43 1 1")" = 1 ]'; t "radio service restarted: everything again" '[ "$(n "^53 .* 1 6 1")" = 1 ]'
new; ev org.ofono; until_ '[ "$(n "^43 1 1")" = 1 ]'; t "oFono restarted: everything again" '[ "$(n "^41 1 0 1")" = 1 ]'
new; set_ mcc 222; ev MobileCountryCode; until_ '[ "$(n "^41 1 0 0")" = 1 ]'; quiet; t "abroad: withdrawn, back to the plain setting" '[ "$(n "^43 2 1")" = 1 ] && [ "$(n "^49")" = 0 ] && [ ! -L /system/bin/iptables ]'
new; : >/t/mcc; ev MobileCountryCode; quiet; t "abroad, then no network: still off" '[ ! -s /t/calls ]'
set_ mcc 208; ev MobileCountryCode; until_ '[ "$(n "^43 1 1")" = 1 ]'; t "home again: announced" '[ -L /system/bin/iptables ]'
new; : >/t/mcc; ev MobileCountryCode; quiet; t "at home without coverage: still announced" '[ ! -s /t/calls ]'
new; term; t "stop: ends, all undone" '[ "$(n "^43 2 1")" = 1 ] && [ "$(n "^41 1 0 0 0 1 1 1")" = 1 ] && [ ! -L /system/bin/iptables ] && [ ! -e /run/wifi-calling/announced ] && grep -q "ip6tables -w -X oem_wpfa" /t/fw'
}
group_C(){
new; /src/daemon cleanup; t "cleanup after a clean stop: nothing" '[ ! -s /t/calls ]'
set_ mcc 208; start; until_ '[ "$(n "^43 1 1")" = 1 ]'; pkill -KILL -P $P; kill -KILL $P; wait $P 2>/dev/null; new; /src/daemon cleanup; t "killed, then cleanup: undone" '[ "$(n "^41 1 0 0")" = 1 ] && [ ! -L /system/bin/iptables ]'
new; ln -s /else /system/bin/iptables; start; until_ '[ "$(n "^43 1 1")" = 1 ]'; term; t "somebody else's iptables link: kept, calls still announced" '[ "$(readlink /system/bin/iptables)" = /else ] && grep -q "not ours" /t/log'; rm /system/bin/iptables
new; set_ sim 20801; start; quiet; t "other operator: nothing sent" '[ ! -s /t/calls ] && grep -q "not in the settings" /t/log'; set_ sim 20815; ev MobileNetworkCode; until_ '[ "$(n "^43 1 1")" = 1 ]'; t "right SIM later: announced" 'true'; term
new; touch /t/refuse; start; quiet; rm /t/refuse; until_ '[ "$(last)" = "Wi-Fi announced to the modem" ]'; t "radio service not ready: tried again" 'grep -q "refused" /t/log && [ "$(last)" = "Wi-Fi announced to the modem" ]'
pkill -f "tail -n0 -F /t/events"; until_ '! kill -0 $P 2>/dev/null'; wait $P; r=$?; t "event source lost: ends with an error, undone" '[ "$r" = 1 ] && [ ! -e /run/wifi-calling/announced ]'
}
group_D(){  # slow normal period (6 s), fast one during a call (0.5 s)
  echo "$(date +%s) +EWFC:1" >>/t/radiolog   # calls already on Wi-Fi
  start; until_ '[ "$(n "^43 1 1")" = 1 ]'; sleep 1
  new; set_ rssi -80; sleep 2.5; t "no call: level not read at once" '[ ! -s /t/calls ]'
  set_ rssi -60; echo 'x "State" s "active"' > /t/voice; echo 'signal time=1 sender=:1 member=CallAdded' >> /t/events; sleep 1; new
  set_ rssi -70; until_ '[ "$(n "^56 -70 60 1")" = 1 ]'; set_ rssi -82; until_ '[ "$(n "^56 -82 60 1")" = 1 ]'; t "call: every level change sent quickly, nothing else" '[ "$(cat /t/calls | tr "\n" ";")" = "56 -70 60 1;56 -82 60 1;" ]'
  new; set_ ap 02:00:00:00:00:cc; until_ '[ "$(n "^49")" = 1 ]'; t "call: other access point seen quickly" 'grep -q "00:CC" /t/calls && [ "$(n "^41")" = 0 ]'
  new; set_ wifi idle; ev State; until_ '[ "$(n "^54")" = 1 ]'; sleep 1; t "call: Wi-Fi lost, only the network withdrawn" '[ "$(wc -l </t/calls)" = 2 ]'
  new; set_ wifi online; ev State; until_ '[ "$(n "^49")" = 1 ]'; t "call: Wi-Fi back" '[ "$(n "^41")" = 0 ]'
  : > /t/voice; echo 'signal time=2 sender=:1 member=CallRemoved' >> /t/events; sleep 1.2; new; set_ rssi -50; sleep 2.5; t "call ended: slow again" '[ ! -s /t/calls ]'
  term
}
group_E(){  # the wifi-calling command: settings, checks, and the daemon without settings
  export WFC_CONF=/t/c WFC_TABLE=/test/table.xml WFC_HW=/t/hw; echo ID=jp2601 >/t/hw; echo ofono-binder-plugin-1.1.28+x.wfc.ims.iwlan.1 >/t/plugin; : >/t/sys
  w(){ bash /src/wifi-calling "$@" >/t/o 2>&1; }; v(){ ( . /t/c; echo "${sim_operators}|${home_mcc}|${country}|${modem}|${slot}" ); }
  w on; t "on without settings: refused" 'grep -q "run wifi-calling setup" /t/o && ! grep -q enable /t/sys'
  w setup; t "setup: French SIM" '[ "$(v)" = "20815|208|FR|/ril_0|slot1" ]'
  set_ sim 310260; w setup 2; t "setup: country with several codes, 3-digit operator, second slot" '[ "$(v)" = "310260|310 311|US|/ril_1|slot2" ] && grep -q 20815 /t/c.old'
  set_ sim 23410; w setup; t "setup: code shared by several countries, the main one" '[ "$(v)" = "23410|234 235|GB|/ril_0|slot1" ]'
  cp /t/c /t/before; set_ sim 99901; w setup; r=$?; t "setup: unknown country, settings untouched" '[ $r = 1 ] && cmp -s /t/c /t/before'
  : >/t/sim; w setup; r=$?; t "setup: no SIM, settings untouched" '[ $r = 1 ] && cmp -s /t/c /t/before && [ -z "$(ls /t/c.?????? 2>/dev/null)" ]'
  set_ sim 20815; echo 'x "State" s "active"' >/t/voice; w setup; r=$?; t "setup during a call: refused" '[ $r = 1 ] && cmp -s /t/c /t/before'; : >/t/sys; w off; r=$?; t "off during a call: refused" '[ $r = 1 ] && ! grep -q disable /t/sys'; : >/t/voice
  echo yes >/t/active; w setup; t "setup while running: service restarted" 'grep -q "restart wifi-calling" /t/sys'; rm /t/active
  w on; t "on: started and enabled" 'grep -q "enable --now" /t/sys'
  echo ofono-binder-plugin-1.1.28-1.16.1.jolla >/t/plugin; : >/t/sys; w on; r=$?; t "on with the stock plugin: refused" '[ $r = 1 ] && ! grep -q enable /t/sys'; w status; t "status: warns about the stock plugin" 'grep -q WARNING /t/o'
  echo ID=other >/t/hw; w setup; r=$?; t "other phone: refused" '[ $r = 1 ] && grep -q "not a Jolla Phone 2026" /t/o'
  set_ sim 20815; echo ID=jp2601 >/t/hw; : >/t/dns; echo "192.0.2.9 STREAM x" >/t/dnsanswer; w setup; t "gateway published: said, 2-digit operator padded to 3" 'grep -q "gateway: found" /t/o && [ "$(cat /t/dns)" = "epdg.epc.mnc015.mcc208.pub.3gppnetwork.org." ]'
  set_ sim 310260; : >/t/dns; echo "2001:db8::9 STREAM" >/t/dnsanswer; w setup; t "gateway with IPv6 only, 3-digit operator" 'grep -q "gateway: found" /t/o && grep -q mnc260.mcc310 /t/dns'
  set_ sim 23408; echo "127.0.0.1 STREAM x" >/t/dnsanswer; : >/t/dns; w setup; r=$?; t "unknown operator (127.0.0.1): not found, settings written all the same" '[ $r = 0 ] && grep -q "nothing published" /t/o && grep -q mnc008 /t/dns && [ "$(v)" = "23408|234 235|GB|/ril_0|slot1" ]'
  : >/t/dnsanswer; w setup; r=$?; t "no answer: not found, does not block" '[ $r = 0 ] && grep -q "nothing published" /t/o'
  echo idle >/t/net; : >/t/dns; w setup; r=$?; t "no internet: says so, asks nothing" '[ $r = 0 ] && grep -q "not checked" /t/o && [ ! -s /t/dns ]'; rm /t/net; set_ sim 20815; w setup
  umount /etc/wifi-calling.conf 2>/dev/null; new; sed 's#/etc/wifi-calling.conf#/t/none#g' /src/daemon >/t/d; bash /t/d >>/t/log 2>&1 & P=$!; quiet; t "daemon without settings: nothing sent" '[ ! -s /t/calls ] && grep -q "no settings yet" /t/log'; term
  new; sed 's/^sim_operators=.*home_mcc="208"/&/' /t/before >/dev/null; printf 'sim_operators="310260"; home_mcc="310 311"; country="US"; modem="/ril_0"; slot="slot1"; relay="yes"\n' >/t/us; sed 's#/etc/wifi-calling.conf#/t/us#g' /src/daemon >/t/d; set_ sim 310260; set_ mcc 311; bash /t/d >>/t/log 2>&1 & P=$!; until_ '[ "$(n "^43 1 1")" = 1 ]'; t "second code of the country: announced with its country" 'grep "^49 " /t/calls | grep -q "\"US\"u"'
  new; set_ mcc 31; ev MobileCountryCode; until_ '[ "$(n "^41 1 0 0")" = 1 ]'; t "part of a code is not a match: withdrawn" '[ "$(n "^43 2 1")" = 1 ]'; term
}
group_F(){  # the icon follows what the modem reports, not what we asked for
  icon(){ tail -1 /t/icon 2>/dev/null; }; modem(){ echo "$(date +%s) x handleWfcStateChanged, +EWFC:$1" >>/t/radiolog; }; : >/t/icon; modem 0
  start; until_ '[ "$(n "^43 1 1")" = 1 ]'; until_ '[ "$(icon)" = negotiating ]'; t "Wi-Fi announced: the icon blinks" '[ "$(icon)" = negotiating ] && [ "$(cat /t/active_key)" = false ]'
  quiet; quiet; t "no answer of the modem, no refusal: no icon" '[ "$(icon)" = off ]'
  modem 1; until_ '[ "$(icon)" = active ]'; t "modem on Wi-Fi: icon" 'true && [ "$(icon)" = active ]'
  a="$(wc -l </t/icon)"; quiet; t "no change: written once, and only recent lines read" '[ "$(wc -l </t/icon)" = "$a" ] && [ "$(tail -1 /t/logreads)" -gt "$(( $(date +%s) - 10 ))" ]'
  kill $R1; sleep 1001 & R3=$!; set_ radio $R3; modem 1; for i in 1 2 3 4 5 6 7; do ev State; sleep 0.5; done; until_ 'grep -q "new radio service" /t/log'; quiet; quiet
  t "radio service restarted, seen after the modem took the Wi-Fi: icon still there" 'grep -q "new radio service" /t/log && [ "$(icon)" = active ]'
  modem 0; until_ '[ "$(icon)" = off ]'; t "modem back on 4G by itself: icon removed" '[ "$(icon)" = off ]'
  modem 1; until_ '[ "$(icon)" = active ]'; set_ wifi idle; ev State; until_ '[ "$(icon)" = off ]'; t "Wi-Fi lost: icon removed" '[ "$(icon)" = off ]'
  sleep 3; set_ wifi online; ev State; until_ '[ "$(icon)" = active ]'; t "Wi-Fi back while the modem never left: icon back" '[ "$(icon)" = active ]'
  set_ online false; ev Online; until_ '[ "$(icon)" = off ]'; t "airplane mode: icon removed" '[ "$(icon)" = off ]'
  sleep 3; set_ online true; ev Online; quiet; t "radio back: not active before the modem says so" '[ "$(icon)" != active ]'
  modem 1; until_ '[ "$(icon)" = active ]'; term; t "service stopped: icon removed" '[ "$(icon)" = off ]'
  touch /t/nosession; : >/t/icon; new; start; until_ '[ "$(n "^43 1 1")" = 1 ]'; modem 1; quiet; rm /t/nosession; until_ '[ "$(icon)" = active ]'; t "phone not unlocked yet at start: icon comes later" '[ "$(icon)" = active ]'; term
}
group_G(){  # self-heal: announce again when the modem stays on the mobile network despite a good Wi-Fi (bug: VoWiFi needed a manual restart)
  export WFC_HEAL=2 WFC_HEAL_RSSI=-82
  modem(){ echo "$(date +%s) x handleWfcStateChanged, +EWFC:$1" >>/t/radiolog; }
  modem 1   # the modem starts on Wi-Fi
  start; until_ '[ "$(n "^43 1 1")" = 1 ]'; quiet
  new; quiet; quiet; t "modem on Wi-Fi: left alone, no re-announcement" '[ "$(n "^41")" = 0 ]'
  new; modem 0; until_ '[ "$(n "^43 1 1")" -ge 1 ]'; t "modem stuck on mobile: full announcement again, like a restart" '[ "$(n "^41 1 0 1 0 1 1 1$")" -ge 1 ] && [ "$(n "^53 .*u 1 6 1")" -ge 1 ] && [ "$(n "^52 ")" -ge 1 ] && [ "$(n "^54 ")" -ge 1 ] && [ "$(n "^49 ")" -ge 1 ]'
  modem 1; quiet; new; quiet; quiet; t "modem back on Wi-Fi: re-announcements stop" '[ "$(n "^41")" = 0 ]'
  new; set_ rssi -90; until_ '[ "$(n "^56 -90")" = 1 ]'; new; modem 0; quiet; quiet; quiet; t "Wi-Fi too weak: left to the modem, no re-announcement" '[ "$(n "^41")" = 0 ]'; set_ rssi -60; until_ '[ "$(n "^56 -60")" = 1 ]'
  new; modem 1; quiet
  echo 'x "State" s "active"' > /t/voice; echo 'signal time=1 sender=:1 member=CallAdded' >> /t/events; sleep 1
  new; modem 0; quiet; quiet; quiet; t "during a call: handover left alone, no re-announcement" '[ "$(n "^41")" = 0 ]'
  : > /t/voice; echo 'signal time=2 sender=:1 member=CallRemoved' >> /t/events; sleep 1; term
}
icon(){ tail -1 /t/icon 2>/dev/null; }; icons(){ uniq /t/icon | tr '\n' ' '; }; resets(){ cat /t/resets 2>/dev/null | wc -l; }; windows(){ cat /t/windows 2>/dev/null | wc -l; }
W=/var/lib/wifi-calling/worked; log(){ grep -q "$1" /t/log; }
group_H(){  # the modem refuses every move to Wi-Fi until it is restarted
  export WFC_HEAL=2; mkdir -p /var/lib/wifi-calling; touch /t/accepting; : >/t/icon; start; until_ '[ "$(icon)" = active ]'; quiet
  t "calls on Wi-Fi: operator remembered, not the SIM number" '[ "$(cat $W)" = 20815 ] && [ "$(cat /t/active_key)" = true ]'
  rm /t/accepting; touch /t/refusing /t/reset_helps; set_ wifi idle; ev State; until_ '[ "$(icon)" = off ]'; echo "$(date +%s) +EWFC:0" >>/t/radiolog; sleep 3
  : >/t/icon; set_ wifi online; ev State; until_ '[ "$(resets)" = 1 ]'; until_ '[ "$(icon)" = active ]'
  t "back home, refused: announced again, modem restarted once, calls back" '[ "$(resets)" = 1 ] && log "refused the Wi-Fi, announcing it again" && [ "$(icon)" = active ]'
  t "icon: blinks, crossed and blinks, blinks, steady" '[ "$(icons)" = "negotiating repairing negotiating active " ]'
  quiet; quiet; t "a while after the repair: icon still there, announced once" '[ "$(icon)" = active ] && ! log "new radio service"'
  t "repaired: no window, nothing pending" '[ "$(windows)" = 0 ] && [ ! -e /run/wifi-calling/reset-pending ]'
  rm -f /t/accepting; touch /t/refusing; echo "$(date +%s) +EWFC:0" >>/t/radiolog; until_ '[ "$(icon)" = failed ]'
  t "same failure soon after: no second restart of the modem, no window" '[ "$(resets)" = 1 ] && [ "$(icon)" = failed ] && [ "$(windows)" = 0 ]'
  term; t "stopped: icon removed" '[ "$(icon)" = off ]'
}
group_I(){
  mkdir -p /var/lib/wifi-calling; touch /t/refusing; : >/t/icon; start; until_ '[ "$(icon)" = failed ]'; t "never worked with this operator: crossed icon, modem left alone, no window" '[ "$(resets)" = 0 ] && [ "$(icon)" = failed ] && [ "$(windows)" = 0 ]'; term
  echo 20815 >$W; set_ locked '1 "pin"'; set_ ofono_start 900000000; start; until_ '[ "$(windows)" = 1 ]'; t "oFono may not know the PIN: modem left alone, window instead" '[ "$(resets)" = 0 ] && log "may not know the SIM PIN"'
  rm /t/ofono_start; rm -f /run/wifi-calling/asked /t/windows; term; echo 'x "State" s "active"' >/t/voice
  start; echo 'signal time=1 sender=:1 member=CallAdded' >> /t/events; sleep 5; t "during a call: modem never restarted" '[ "$(resets)" = 0 ]'
  : >/t/voice; echo 'signal time=2 sender=:1 member=CallRemoved' >> /t/events; until_ '[ "$(windows)" = 1 ]'; t "call over, modem restarted without success: window, once" '[ "$(resets)" = 1 ] && [ "$(windows)" = 1 ] && [ "$(icon)" = failed ]'
  : >/t/sys; echo "'stay'" >/t/answer; quiet; t "stay as is: no restart of the phone, icon still crossed" '! grep -q reboot /t/sys && [ "$(icon)" = failed ]'
  set_ wifi idle; ev State; until_ '[ "$(icon)" = off ]'; t "Wi-Fi left: no icon" '[ "$(icon)" = off ]'; set_ wifi online; ev State; until_ '[ "$(icon)" = failed ]'; quiet; t "back again: no new restart of the modem, no new window" '[ "$(resets)" = 1 ] && [ "$(windows)" = 1 ]'
  term; rm -f /run/wifi-calling/{asked,last-reset,reset-pending} /t/windows; start; until_ '[ "$(windows)" = 1 ]'; echo 'x "State" s "active"' >/t/voice; echo "'restart'" >/t/answer; quiet; t "restart chosen during a call: waits" '! grep -q reboot /t/sys'
  : >/t/voice; until_ 'grep -q reboot /t/sys'; quiet; t "restart chosen: phone restarted once" '[ "$(grep -c reboot /t/sys)" = 1 ]'; term
}
"group_$1"
t "no address, name or number in the journal" '! grep -qE "([0-9]{1,3}\.){3}|:.*:.*:|Te st|[0-9]{7}" /t/alllog /t/log'
echo "RESULT ${ok} OK, ${ko} KO"; [ "$ko" = 0 ]
