# Connection map: laptop, scope, handheld

Status: **DECIDED 2026-11-17 (the author): Layout B.**
**Change planned 2026-11-30 (the author):** add the focuser on the scope's USB hub via Moonlite over the box's USB-C, Wi-Fi
Alpaca kept as a second path. Plan and open questions: `docs/design/moonlite_usb.md`. Built 11-30, not flashed.
**Decided 2026-12-01 (the author): laptop only.**
- **EAA:** cameras, mount (RJ12 cable) and focuser (box USB-C, Moonlite) all on the powered hub at the scope → 50 ft
  fiber USB 3 → laptop in the car. SharpCap is the one interface: GoTo, plate solving, autofocus.
- **Visual:** SharpCap with the 225C on the laptop, or the phone's SynScan Pro on the GTi's own Wi-Fi, by hand.
- No Pi at the scope; no pad-slew relay; the box never talks to the GTi.
- **Two paths, both maintained (the author 12-01):**
  - **USB / laptop-only (primary, EAA):** focuser over Moonlite on the hub; SharpCap does GoTo, solving, autofocus.
  - **Wi-Fi pad link (kept, dormant):** box pad slews, Targets page, box AF/Bahtinov buttons, pod slew keys. The code
    stays in the firmware and keeps being built and tested, but it has **no laptop end** since CenterBox retired, so
    those keys do nothing today. **Setup > PAD LINK: OFF / ON** (saved, default OFF, built 12-01): OFF hides
    them (Targets nav, AF/Bahtinov buttons, ALT-AZ pad mode, glove PAD page, pad dot), refuses pod slews and pad
    hosts; ON brings them all back. One firmware, no git branches. A slew relay could revive the path later.
- Cable: YSerendept AC-50FT, USB-A at the laptop, **USB-C male at the device end** (the hub needs a USB-C upstream
  port, or a short adapter). Listed as backward compatible with USB 2.0; confirm on the bench.
- The table below is the 11-17 layout. Its Wi-Fi rows still describe the dormant pad-link path.

## The constraint
The laptop has one Wi-Fi radio, so it can join only one network at a time. The GTi can be reached two ways:
- over its own Wi-Fi access point (SynScan), or
- over the RJ12 → USB (FTDI) cable.

If the handheld also uses Wi-Fi, the laptop, the handheld and the mount all have to share a single network. That leaves two layouts.

## Layout B (chosen): mount on the cable, handheld on Wi-Fi
This follows the earlier decision (08/09): "RJ12 FTDI cable ordered → switch mount to USB/serial via Device Hub". The cable is more reliable than the GTi's Wi-Fi.

| Link | Medium | Laptop end | Software |
|---|---|---|---|
| SV705C (main camera, EAA) | USB 3 cable | **USB 3 port, direct** (bandwidth) | SharpCap |
| 225C (guide / plate solve) | USB 2 cable | hub at the scope, or a laptop port | SharpCap (CenterBox retired 11-28) |
| GTi mount | RJ12 → USB FTDI cable | hub at the scope, or a laptop port | SynScan App driver → Device Hub |
| Handheld: focuser | Wi-Fi, ASCOM Alpaca | laptop Wi-Fi | SharpCap focuser (Alpaca) |
| Handheld: pad slews | Wi-Fi, small TCP link, port 4031 (doc 10 messages: move, stop, rate, `hb` every 200 ms; `ka` keepalive both ways; box found at 192.168.4.1 or by Alpaca discovery) | laptop Wi-Fi | CenterBox → `MoveAxis` (**retired 11-28: no laptop end now**) |
| Phone (Stellarium Mobile) | Wi-Fi | laptop Wi-Fi | CenterBox LX200, TCP 4030 (**retired 11-28**) |

- **Which network:** the handheld runs its own access point (e.g. `ScopeNet`), and the laptop and phone join it.
  - This needs no internet and works at a dark site.
  - Firmware option: join a named network first (for example, a laptop hotspot or home Wi-Fi for bench work), and fall back to hosting its own access point.
  - Cost: during a battery swap the network drops for a few seconds. SharpCap loses the focuser, but the cameras and mount stay up on USB.
- **Cables to the laptop:** 3. With a hub at the scope: 2 (the 705C stays direct, everything else goes through the hub).

## Layout A: everything on the GTi's Wi-Fi
The laptop, handheld and phone all join the GTi's own access point, so no mount cable is needed.
- **Cables to the laptop:** 2 (the 705C and the 225C). No hub needed.
- **Unverified risks:**
  - The GTi access point's client limit.
  - Whether it passes traffic between two clients (laptop ↔ handheld). Alpaca and the pad link need that.
  - Its range and reliability.
  - If any of these fails, the focuser and pad go down with the mount link.
- Worth a 10-minute test once the handheld is on Wi-Fi: join the GTi access point with both the laptop and the handheld, and ping between them.

## Hub at the scope?
Not required. It's a tidiness choice.
- Without a hub (B): 3 cables, which fits a laptop with 2 USB-A + 2 USB-C ports (a C-to-A adapter may be needed).
- With a hub, 2 cables to the laptop:
  - **Use a small powered USB 2 or USB 3 hub on the mount/tube for the 225C and the mount cable.** Those are low bandwidth.
  - Power it from the 12 V supply if it has a DC input. Otherwise use a short USB feed.
  - Keep the 705C on its own USB 3 port: a busy hub can drop frames.
  - Label both ends of every cable, and route them all through the GTi arm in one bundle with slack for the full altitude swing.

## Handheld power
The battery stays. The motor needs about 7–8 V, which USB doesn't provide, and a tethered box would need a power lead as well as data.

The modes need no switch:
- **Battery only, no laptop:** visual. Motor focus, keypad, presets; every move ends inward.
- **Laptop present:** the box finds the laptop over Wi-Fi. SharpCap autofocus (EAA), guiding and pad slews.
