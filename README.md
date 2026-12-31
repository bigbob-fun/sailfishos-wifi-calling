# Wi-Fi calling (VoWiFi) on the Jolla Phone 2026

Calls of the normal Phone app go through Wi-Fi when you are connected, and move to 4G when you leave.

![Status bar: Bluetooth, Wi-Fi calling icon, Wi-Fi, 4G](screenshots/status-bar-icon.png)

**Tested only with the French operator « Free Mobile », on one phone:** Jolla Phone 2026, Sailfish OS 5.2.0.23. It is a beta: please read the limits first.

## Limits

- **Your operator must allow Wi-Fi calling** for your SIM. On my side, I can only test with « Free Mobile »: please tell me how it goes with yours.
- **Emergency calls over Wi-Fi are not tested.** Do not rely on this for emergency calls.
- **Not tested without any mobile coverage, nor in flight mode.** The service sends nothing in flight mode.
- **With the operator « Free Mobile », SMS you send still leave through the mobile network.** SMS you receive come through Wi-Fi. « Free Mobile » has accepted SMS over Wi-Fi [since July 2024](https://www.universfreebox.com/article/568909/free-mobile-annonce-lactivation-du-sms-par-wifi-pour-tous-ses-abonnes) (in French), but the modem of the phone has a built-in list of operators without it, and « Free Mobile » is still in that list. Owners of a Galaxy Note 20 and a Xiaomi Redmi 10 report the same problem with this operator [in this topic](https://forum.universfreebox.com/t/impossible-denvoyer-des-sms-via-wifi-en-mode-avion-wifi-active-ou-sans-reseau-mobile-mais-avec-wifi-note-20/75961) (in French). Most operators are not in the list, so it may work with yours (not tested).
- **Only in the country of your SIM.** Abroad, the service switches itself off.
- **The second SIM slot is not tested.** One SIM at a time.
- **Battery use is not measured yet.**
- **Risk at startup.** Jolla warns that if oFono cannot start, the phone can get stuck on boot, and their support can then only recommend a factory reset. Back up your data first, and keep the stock package.
- **Jolla Phone 2026 only.** The commands refuse to run on another phone.

## What was tested

All tests were made **only with a SIM of the French operator « Free Mobile »** (208-15), on one phone.

| | At home, Wi-Fi connected | Outside, 4G only |
|---|---|---|
| **Outgoing call** | ✅ over Wi-Fi | ✅ over 4G |
| **Incoming call** | ✅ over Wi-Fi | ✅ over 4G |
| **SMS received** | ✅ over Wi-Fi | ✅ over 4G |
| **SMS sent** | ✅ arrives, but leaves through 4G | ✅ over 4G |
| **SMS sent and received during a call** | ✅ | received only: ✅ |

| Other tests | Result |
|---|---|
| Leaving home during a call: Wi-Fi → 4G → Wi-Fi | ✅ same call, no cut |
| Calls with a landline, both ways | ✅ over Wi-Fi |
| Incoming call after 10 minutes, screen off | ✅ over Wi-Fi |
| Calls with a Bluetooth headset | ✅ Wi-Fi and 4G |
| Restart of the phone | ✅ comes back by itself |
| Wi-Fi calling slips back to the mobile network on its own | ✅ announced again by the daemon, no manual restart |
| Flight mode with Wi-Fi, or no mobile coverage at all | ❓ not tested |
| Emergency calls over Wi-Fi | ❓ not tested |
| Another operator, another country, second SIM slot | ❓ not tested |
| Battery use | ❓ not measured |

## What is inside

| Package | Role |
|---|---|
| `ofono-binder-plugin` (rebuilt) | lets the modem open its operator connection (IMS) over Wi-Fi |
| `sailfish-wifi-calling` | service that tells the modem about the Wi-Fi network, as Android does, and the `wifi-calling` command |
| patch *Status bar: Wi-Fi calling icon* | small handset with waves, shown while the modem really has its calls on Wi-Fi |

The modem does the rest itself: encrypted tunnel to the operator, registration and voice.

## Install

You need [developer mode](https://docs.sailfishos.org/Support/Help_Articles/Enabling_Developer_Mode/), and [Patchmanager](https://openrepos.net/content/patchmanager/patchmanager) 3.x for the icon. Back up your data first: **the package that runs the whole telephony is replaced.** Keep another phone within reach.

**1. Keep the stock package**, to be able to go back. In a terminal on the phone, open a root shell with `devel-su`, then:

```
mkdir -p /root/stock-wifi-calling && cd /root/stock-wifi-calling
pkcon -p -y download . ofono-binder-plugin
ls
```

Go on only if the `ofono-binder-plugin` file is there.

**2. Install.** As root (`devel-su`), download the newest [release](https://github.com/bigbob-fun/sailfishos-wifi-calling/releases) into a dedicated folder and install from there, so no other package can be touched:

```
mkdir -p ~/bigbob-deployments && cd ~/bigbob-deployments && rm -f ./*.rpm
curl -fsSL https://api.github.com/repos/bigbob-fun/sailfishos-wifi-calling/releases/latest | grep -oE '"browser_download_url": *"[^"]+\.rpm"' | cut -d '"' -f4 | while read -r u; do curl -JLO "$u"; done
rpm -Uvh ./*.rpm
```

**3. Restart the phone**, enter your PIN, and check that a normal call works.

**4. Turn it on**, as root:

```
wifi-calling setup
wifi-calling on
```

`setup` reads the operator and the country of your SIM, and writes them to `/etc/wifi-calling.conf`. Check that the line it shows is right. If you change your SIM, run it again.

It also looks in the DNS for the Wi-Fi calling gateway that many operators publish under a standard name:

- **found**: worth a try, but the operator can still refuse your SIM or this phone;
- **nothing published**: it may not work, but some operators use another name or answer only in their country. You can still try.

**5. Check.** Connected to Wi-Fi, wait one minute, then as root:

```
wifi-calling status
```

`modem: calls go through Wi-Fi` means that it works. If it still says "mobile network" after a few minutes, your operator probably refuses: use `wifi-calling off`.

**6. The icon (optional):** turn on *Status bar: Wi-Fi calling icon* in Settings → Patchmanager. The home screen restarts and closes your apps. The icon can take about 15 seconds to follow a change.

A Sailfish OS update may put the stock `ofono-binder-plugin` back: Wi-Fi calling then stops, and `wifi-calling status` says so. Install these packages again only if they are made for the new version.

## Go back

`wifi-calling off` is enough to have calls on the mobile network only.

To remove everything, turn the patch off in Patchmanager, then as root, and restart the phone:

```
wifi-calling off
rpm -e sailfish-wifi-calling
cd /root/stock-wifi-calling && rpm -Uvh --oldpackage *.rpm
```

## What leaves the phone

- The service talks to the modem only, never to the internet. `wifi-calling setup` makes one DNS request, with the code of your operator. The modem opens the tunnel to your operator.
- The modem receives the name of the Wi-Fi network, its addresses, its signal level and your country, as on Android. No position is sent. What the modem then passes on to the operator is not known to me.
- The journal of the service holds no network name, address or phone number.

## Tell me if it works

In [the forum topic](https://forum.sailfishos.org/t/38625), please give: country, operator, what `wifi-calling setup` and `wifi-calling status` say, and whether the sound is good both ways. Do not post the radio log of the phone: it can contain private data.

## How it works

1. The IMS data profile was sent with an empty list of allowed networks (`bearerBitmap` = 0). The MediaTek radio service seems to read this as "everything except Wi-Fi", so the modem never tried. The rebuilt plugin lists the networks, Wi-Fi (IWLAN) included, for the IMS profile only.
2. On Android, a MediaTek service tells the modem about the Wi-Fi network. Nothing does this on Sailfish OS. The service here sends the same messages, and follows connman and oFono.

## Build

- `sailfish-wifi-calling`: `./build.sh`, on any Linux with `rpmbuild`.
- Tests: `tests/run.sh`, on a Linux PC with `bwrap`. They run in a simulated phone, nothing is sent to a real one.
- `ofono-binder-plugin` 1.1.28: from commit `05f4cee` of [its repository](https://github.com/mer-hybris/ofono-binder-plugin), `git am` the files of `packages/ofono-binder-plugin-1.1.28`, then `sfdk build`. Patches 1 and 2 are fixes for access to the SIM, not needed for Wi-Fi calling. Patch 4 comes from [pull request 87](https://github.com/mer-hybris/ofono-binder-plugin/pull/87).

My code is under BSD-3-Clause. `ofono-binder-plugin` keeps its own licence (GPLv2). The Patchmanager patch only contains the differences with the file of Jolla.

*(Written with help from Claude Code; tested and checked by me.)*
