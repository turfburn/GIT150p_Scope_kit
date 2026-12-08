# Moonlite over USB: focuser on the scope's USB hub

Status: **FLASHED 2026-12-07** (with PAD LINK, 12-01), box on USB only (pack off). Native tests pass; 47.7 % flash.
Laptop-side bench checks done 12-07 (below); driver/SharpCap bench test still to run. This reverses part of the 11-17 layout B decision
("USB on the box for flashing/logs only; Moonlite dropped"). Wi-Fi Alpaca stays as a second path.

## Why
- Winter: run everything from the car through one link. **Chosen 2026-11-30 (the author): a 50 ft fiber-optic USB 3
  cable** from the laptop to the powered hub at the scope (self-contained scope, one cable to the car). The focuser
  then travels with the cameras and mount instead of needing the laptop on the box's Wi-Fi.
- The laptop's one Wi-Fi radio is freed (home network / Remote Desktop).
- 11-28: the box was off Wi-Fi all night (power fault), so no autofocus. A cable link removes Wi-Fi as a failure point.
- USB also powers the display board from the hub (the motor still runs on the pack).

## What we have already
- USB-C on the board is native USB-Serial/JTAG (`303A:1001`, COMx), `Serial` at 115200, CDC on boot.
- D1 is fitted (carrier rev 5), so USB + pack together is safe (U2 back-feed, 11-17).
- `logf()` writes to USB **and** to UART0 on P1 (`Serial0`), so logs have a second home.
- `AlpacaFocuser` (lib/core/alpaca.h) already maps internal µsteps <-> full steps with the bottom-stop offset, checks
  0..MaxStep, and starts moves through `Focuser::moveTo` (inward finish, soft limits, inhibits). Moonlite reuses it.
- The case has a USB-C opening on the right wall with a TPU stopper plug (ctrl_case.scad `usb_plug`).

## Protocol (Moonlite, the subset ASCOM drivers use)
Frames are `:` ... `#`. Positions are 4 hex digits (0000–FFFF); ours are Alpaca full steps (MaxStep 2936 today).

| Command | Reply | Our action |
|---|---|---|
| `:GP#` | `XXXX#` | current position (full steps) |
| `:GN#` | `XXXX#` | target set by `:SN` |
| `:SNxxxx#` | — | store target (clamped to 0..MaxStep) |
| `:FG#` | — | `move(target)` (inward finish as always) |
| `:FQ#` | — | halt |
| `:GI#` | `01#` / `00#` | moving |
| `:GT#` | `XXXX#` | board die sensor (`temperatureRead()`), half degrees, signed; reads above ambient (Q3) |
| `:GV#` | `XX#` | firmware version, e.g. `10#` |
| `:GH#`, `:SF#`, `:SH#` | `00#` / — | half-step query/set: always full step, sets ignored |
| `:GD#`, `:SDxx#` | `XX#` / — | step delay: reply a fixed value, sets ignored (speed is ours) |
| `:GC#`, `:SCxx#`, `:+#`, `:-#`, `:POxx#`, `:C#`, `:GB#` | fixed / — | temperature compensation: not supported, accepted quietly |
| `:SPxxxx#` | — | **ignored** (Q1); logged on P1 |

Unknown frames are ignored. A refused `:FG#` (battery, driver, boot prompt) can't be reported in Moonlite, so the
position simply doesn't change and SharpCap's AF fails visibly; the box shows the reason as it does for Alpaca.

## Firmware changes
1. **`lib/core/moonlite.{h,cpp}`**: transport-free parser like `alpaca.cpp`. Feed it bytes, it returns reply strings
   and calls an `AlpacaTarget&` (the existing `alpacaDev`). Native tests in `test/test_moonlite.cpp`: each command,
   hex parsing, clamping, partial and garbage frames, SP refused, moves going through `Focuser` (inward finish).
2. **`App::pollSerial()`**: a `:` starts a Moonlite frame up to `#`; anything else stays a text command (`az`, `diag`).
3. **Logging**: Moonlite replies and log lines must not mix on USB. Setting **USB: LOGS / MOONLITE** (Setup page,
   saved in the padding after `Settings::version`, so old blobs read LOGS). In Moonlite mode `logf()` skips USB
   from boot (P1 UART still gets everything), so no stale log text waits when the driver opens the port.
   As built: the first Moonlite frame also switches the port to Moonlite for the session; a typed text-command line
   switches back to logs for the session. Default LOGS; set MOONLITE on the box after the bench test.
   Caveat: the ROM bootloader still prints a few lines on USB at every reset; a driver that opens the port right
   after a reboot may see them before its first reply (bench test 1).
4. **Remote lockout**: Moonlite moves use `Source::Alpaca` (or a new `Source::Serial` treated the same), so the
   existing SharpCap lockout (box keys refused while the host moves + 5 s) and the link dot cover it.
5. **Connection state**: "connected" = a valid Moonlite frame in the last N seconds (STAND-IN 10 s); drives the link
   dot like Alpaca. Only one host should drive at a time; nothing arbitrates between Alpaca and Moonlite beyond the
   normal "last move wins".
Flash cost: small (no new libraries).

## Host setup (laptop)
- Install the MoonLite ASCOM focuser driver (Moonlite's own single-focuser driver, or another Moonlite-compatible
  ASCOM driver). In its setup: COM port (COM9 or whatever the hub path gives), **max position = MaxStep (2936)**,
  temperature compensation off, backlash 0.
- SharpCap: focuser = that driver; backlash None (firmware finishes inward); step sizes as for Alpaca (fine 2–3,
  coarse ~40).
- Through VirtualHere the COM port appears the same way; the port number may change.

## Bench results 2026-12-07 (laptop scripts, box on USB, pack off, no moves)
- Boot fine; `diag` works. `:GV#` 10, `:GP#`/`:GN#` 09E1 (2529 full steps), `:GT#` 0042 (33 C die), `:GH#` 00.
- **Fixed: stuck replies.** ~1 in 7 short replies sat in the core's HWCDC TX ring until the next write (a driver
  sending one query and waiting got nothing for 8 s+). Cause: TX-empty interrupt left disabled. Fix in
  `hal_board.cpp` (`usb_write` + `usb_poll`): re-arm FIFO flush + IN_EMPTY for `USB_KICK_MS` (200) after a reply.
  `Serial.flush()` can't be used (with the 0 ms TX timeout it drops the buffer). After: 100/100 single queries,
  median 16 ms, max 25 ms.
- **Reset on connect (test 1): depends on RTS.** 5 open/query/close cycles each: DTR off + RTS off (System.IO.Ports
  default) 0 resets; DTR on only 0; RTS on only 1; DTR + RTS on (pyserial default) 5/5 reset. Queries answered in
  every case (the reset comes at close). So the real ASCOM driver must not assert RTS: check with the boot counter
  (`diag`) while connecting it 10 times. If it does assert RTS, look for a driver setting first; a firmware-side
  disable of the USB-Serial/JTAG chip reset is not researched yet (no eFuse changes).

- **Driver: MoonLite DRO (focuser.com "MoonLite DRO Setup.zip", v6.2.5270), ProgID `ASCOM.MoonliteDRO.Focuser`.**
  Its setup scan finds the box on COM9 as a MoonLite controller (Motor 1). Connect reads Position 2529, Temperature
  39 C. **Test 1 PASSED 12-07:** setup scan + 11 connect/disconnect cycles, boot counter stayed #50 (uptime kept
  counting), so this driver leaves RTS off. Driver settings: Max Value must be **2936** (default 10000), Set
  Position unchecked, temperature compensation off, Full step.

- **Test 2 PASSED 12-07 (the author, SharpCap over the MoonLite DRO driver):** moves of 10/100/1000 change the box by
  exactly 16 usteps per step (5.28 um), right direction, and every move finishes inward.

- **Test 3 (12-07, pack off):** move refused; the MoonLite driver raises "Error doing a Move" and SharpCap shows it
  (no hang): good. But afterwards the box had a "USB reset" (host-triggered; cause not pinned: SharpCap's
  auto-reconnect through the driver, or the cable being pulled/replugged) and sat at the boot prompt (INH_BOOT 0x08),
  so moves kept failing. Then SharpCap reported "Command error in Connected" on a fresh start while the box answered
  `:GP#` fine: the driver's local server `ASCOM.Moonlite.Server.exe` (out-of-process, outlives SharpCap) was stuck.
  **Recovery:** answer the box's position prompt; close SharpCap; end `ASCOM.Moonlite.Server` (Task Manager); restart.
  Retest 3 and 4 cleanly; find what issues the USB reset.

- **Correction + test 4 (12-07):** the box did NOT reset on cable unplug/replug (session ran 386 s through it, ended
  "move end"). The USB resets (#51, #52) were caused by Claude's diagnostic port opens (.NET, DTR/RTS off) right
  after the MoonLite driver lost the port abruptly (unplug, or its server killed): the driver holds RTS asserted, the
  Windows line state keeps it, and the next open passes through RTS on / DTR off. Clean driver disconnects don't.
  **Don't open COM9 with another tool after the driver dropped it; power-cycle or let the driver reopen.**
  Unplug mid-move: box stops, keeps running on the pack (pass). **Reconnect after replug FAILS:** the MoonLite DRO
  server keeps the dead port handle; SharpCap's Connected toggle errors. Recovery = close SharpCap, end
  `ASCOM.Moonlite.Server`, restart. Open: is that acceptable for a fiber dropout, or try another Moonlite driver /
  fall back to Wi-Fi Alpaca.

- **Decision (the author 12-07): accept the restart step** as the field recovery after a USB/fiber dropout (no driver
  change). Recovery: answer the box's position prompt if shown; close SharpCap; end `ASCOM.Moonlite.Server`
  (Task Manager, or `Stop-Process -Name ASCOM.Moonlite.Server`); restart SharpCap and connect the focuser.

## Bench test (the author, before relying on it)
1. **Reset on connect:** with the box running, connect/disconnect the driver 10 times (SharpCap and the ASCOM
   diagnostics tool). Pass = no reboot (check the boot counter / `diag`). The S3's USB-Serial/JTAG resets on certain
   DTR/RTS patterns; .NET drivers usually leave both low, but this must be seen, not assumed.
2. Position read matches the box display (full steps); moves in/out by 10, 100, 1000; every move ends inward.
3. Refusals: boot prompt unanswered, pack out (driver off): move refused, nothing moves, SharpCap doesn't hang.
4. USB unplugged mid-move: the move finishes (or halts) cleanly; box keeps working on the pack.
5. Power: box on USB with the pack switch OFF stays on (screen lit, driver off). Note this changes "switch off =
   box off" when the hub is plugged in.
6. SharpCap autofocus run on a star (night) over USB, then the same over Wi-Fi to confirm both paths.

## Answers (the author 11-30)
- **Q1. `:SP` sync: ignored.** Zero stays owned by AUTO-ZERO / RE-ZERO on the box.
- **Q2. Autofocus is started from SharpCap** when on USB; the box AF/Bahtinov buttons stay Wi-Fi only.
- **Q3. Temperature: the board's own sensor** (ESP32-S3 die), "not perfect but pretty close". Also shown in the
  status bar (was `--.-`). Alpaca Temperature still NotImplemented.
- **Q4. No Wi-Fi-off option** for now.
- **Q5. Cable:** The author handles it in the cable-management plan.
- **12-01: laptop only.** For EAA, SharpCap is the one interface (GoTo, solving, autofocus); everything is on the hub. Visual
  nights use SharpCap with the 225C, or the phone's SynScan Pro on the GTi Wi-Fi. No Pi, no pad-slew relay, the box
  never talks to the GTi. So the USB link carries focus only.
  Both paths are maintained: the Wi-Fi pad link (pad slews, Targets, box AF buttons, pod slew keys) stays in the
  firmware, dormant, with no laptop end. Setup **PAD LINK: OFF / ON** (`Settings::pad_link`, padding byte 3, old
  blobs read OFF) hides its buttons and refuses pad hosts when OFF; ON restores everything. One firmware, no branches.
- **Cable (12-01):** YSerendept AC-50FT, 10 Gbps active fiber, USB-A host → USB-C device, listed "backward compatible
  with USB 2.0/3.0". Bench: mount FTDI + box enumerate through cable + hub (COM ports appear) before the first night.
- **The author 12-01 on the risks:** box status not visible from the car: accepted for now. Mount power: M18 setup, LiPo
  AAs gave 2 h+ when charged. Windows USB suspend and sleep already off. Phone vs laptop owning the mount: The author
  manages it. Cable failure: a short cable and move closer.

## Phases
1. Parser + tests on the laptop (no hardware). 2. App wiring + setting, build. 3. Flash (**The author's go-ahead**) and
the bench test above. 4. Night test with SharpCap AF over USB. 5. Update `connections.md`, STATUS decisions, and
CLAUDE.md's "USB on the box: flashing/logs only" line.
