# Pad link client (laptop side)

`padlink_client.py` is a CenterBox input module. It connects to the focuser handheld's
PAD screen over TCP (box = server, `192.168.4.1:4031`) and turns arrow presses into
`box.submit("move", axis=, rate=)` calls, so the handheld slews the mount through
CenterBox's ASCOM connection. Stdlib only. Tests: `python -m unittest host/test_padlink_client.py -v`.

## Setup
Nothing to copy: `astro-kit/centerbox/centerbox.py` (`start_padlink`) loads this module straight from `host/`
(path set by `padlink.dir` in `centerbox_config.json`). The `padlink` block in that config holds the settings:

```json
"padlink": {
  "host": "192.168.4.1",
  "port": 4031,
  "rates_deg_s": [0.0083, 0.067, 0.27, 1.0],
  "axis_map": {"N": [1, 1], "S": [1, -1], "E": [0, -1], "W": [0, 1]}
}
```
Rates are STANDIN(D5) (about 2x, 16x, 64x sidereal, fast slew); read the real AxisRates. The axis
map is UNCERTAIN(D5): test each arrow on the mount at the slowest rate and flip signs as needed. The default
(E = axis 0 negative) matches CenterBox's `lx200_moves`, so the pad and the phone app agree.
`host` may be `"auto"`: then only Alpaca discovery is used (see Network).

## Network
- The laptop must join the box's Wi-Fi AP (SSID `ScopeFocuser` by default) while the mount stays
  on the RJ12 USB cable, so the laptop talks to both. The AP has no internet.
- Finding the box: the configured `host` first (192.168.4.1 = the box's own AP), then Alpaca discovery
  (UDP 32227 broadcast, also directed per local /24), keeping only replies whose
  `/management/v1/description` says `ScopeFocuser`. That covers the box joining a home network (DHCP).
- Safety: while an arrow is held the box sends `hb` every 200 ms. No `hb` for 0.5 s, or a dropped
  socket, makes the client submit `stop` (abort + zero both axes). Arrow release only zeroes the two axes.
  The box itself ends a slew held for 30 s; CenterBox stops any manual move still running after 60 s.
- Keepalive: both sides send `ka` once a second. Once a side has seen the other's `ka`, 3 s of silence drops
  the link and the client reconnects (a battery swap or a Wi-Fi blip otherwise leaves a dead socket that
  looks alive). `ka` never counts as a heartbeat for a move. The box replaces an old connection when a new one
  arrives and greets it with `hello` again. Two CenterBox copies at once would keep replacing each other:
  run one.
- `af` / `afb` go to the SharpCap bridge (below). CenterBox's own `autofocus` command is only a
  placeholder that overwrites the status message, so `submit("autofocus")` is off by default
  (`centerbox_autofocus: true` to enable).
  The client forwards CenterBox's status `message` to the pad as `MSG` (about once a second).

## SharpCap and the focuser
The box serves ASCOM Alpaca on port 80 (device `focuser/0`, discovery UDP 32227). In SharpCap
Pro, open the focuser selection and look for the Alpaca/ScopeFocuser entry after joining the AP.
UNCERTAIN(D13): whether SharpCap 4.1 lists Alpaca devices directly or only through the ASCOM
Alpaca dynamic client. If it doesn't appear, install the ASCOM Remote/Alpaca dynamic client via
ASCOM Platform 7 (ASCOM Diagnostics / Chooser > Alpaca > Discover) and pick it as an ASCOM focuser.

## Targets and GoTo from the handheld
- `targets`: the client reads `ladder_targets.csv` (pipe format, RA decimal hours, Dec degrees, J2000),
  computes altitude now, and sends `TGT <id>|<name>|<type>|<mag>|<alt>` highest first (max 120, above
  `min_alt`, STANDIN(D22) 15 deg), then `TGTEND <n>`. Site comes from the mount's ASCOM
  `SiteLatitude`/`SiteLongitude` (via `box.mount.t`), else `site_lat`/`site_lon` from config, else the box
  gets `MSG Set site lat/lon in padlink config` and `TGTEND 0`. Needs `targets.py` copied next to
  `padlink_client.py`.
- `goto <id>` refers to the id in the last list sent. It calls
  `box.submit("goto", ra=<hours J2000>, dec=<deg J2000>, source="handheld")`. CenterBox works in J2000
  and its `Mount` wrapper converts to the mount's epoch, so no conversion here.
  Unknown id: `MSG Unknown target`.
- Epoch of the altitude calculation is UNCERTAIN(D22): J2000 used as of-date (error < 0.5 deg, fine for ranking).

## SharpCap autofocus bridge
`sharpcap_bridge/sharpcap_af_bridge.py` is an IronPython 2.7 script that listens on 127.0.0.1:4032
(STANDIN(D19)), takes `af` / `afb`, and replies `ok <text>` or `err <text>`. The client shows the reply on
the box as `MSG`.
1. In SharpCap 4.1 open the startup-scripts setting (File > SharpCap Settings > Startup Scripts;
   check the exact menu in SharpCap 4.1) and add the file. Restart SharpCap (or run the script once from
   the Scripting console). The console prints `sharpcap_af_bridge listening ...`.
2. The SharpCap API names are UNCERTAIN(D19, D20): the script tries a list of guessed paths and replies
   `err autofocus API not found: <tried list>` if none exist.
3. To find the real names: open SharpCap's script console, type `SharpCap.` and read the autocomplete
   (also try `SharpCap.Focusers.` and `SharpCap.SelectedCamera.`). Report the names back, then edit
   `AF_CANDIDATES` / `BAHTINOV_CANDIDATES` at the top of the script.

## Config keys (`padlink` in centerbox_config.json)
`host`, `port`, `rates_deg_s`, `axis_map` (as before), plus `targets_csv` (default: `../astro-kit/ladder_targets.csv`
relative to the module, else `../ladder_targets.csv`), `site_lat`, `site_lon` (east positive; fallback only),
`min_alt` (deg, default 15), `bridge_host` / `bridge_port` (127.0.0.1 / 4032), `centerbox_autofocus` (false).
Pass them as keyword arguments to `PadLink(...)` in the `main()` snippet above, e.g.
`PadLink(box, ..., **{k: p[k] for k in ("targets_csv","site_lat","site_lon","min_alt","bridge_host","bridge_port") if k in p})`.
