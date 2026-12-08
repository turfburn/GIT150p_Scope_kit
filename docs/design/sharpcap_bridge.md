# SharpCap bridge: driving SharpCap from the box (2026-11-20)

How the box's **Autofocus via SharpCap** and **Bahtinov** buttons reach SharpCap, how the bridge finds and
presses things inside SharpCap when there is no scripting call, and a map of SharpCap 4.1's menus for later
features. Code: `host/sharpcap_bridge/sharpcap_af_bridge.py`. Resolves U19; D19/D20 notes below.

## The chain
1. Box button → pad link (Wi-Fi, TCP 4031): the box sends `af` (Autofocus) or `afb` (Bahtinov).
2. Laptop: the pad-link client (`host/padlink_client.py`, normally inside CenterBox) forwards the word to
   `127.0.0.1:4032` and sends the one-line reply back to the box as `MSG <reply>`; the box shows it.
3. SharpCap: the bridge script runs **inside SharpCap's own process** (IronPython 3.4, .NET 8) and listens on
   4032. It can use SharpCap's scripting object (`SharpCap.*`) and, where that has no call, SharpCap's own
   WPF window: menus, buttons and text.

Load the bridge once per SharpCap session in **Scripting > Show Console**:
```python
exec(open(r"C:/path/to/gti150p-scope-kit\host\sharpcap_bridge\sharpcap_af_bridge.py").read())
```
(or add it to SharpCap's startup scripts). SharpCap 4.1 scripting is Python 3: `execfile` doesn't exist.
After that, `reload` re-runs the file from the laptop; no console needed.

## Commands (one line in, one line out: `ok ...` / `err ...`)
| Command | What it does |
|---|---|
| `af` | Autofocus. Opens Tools > Focus Assistant > Multi-Star FWHM Measurement (if needed) and connects its focuser. If a focus scan is already running: `err busy`. If the tool's **Refocus** is enabled (a scan succeeded earlier in the session): presses Refocus. Otherwise: moves the focuser **out** by `SCAN_PREOFFSET_STEPS` (STAND-IN 60 steps ≈ 0.32 mm) and presses **Focus Scan > Negative**, so the scan sweeps **inward** through focus and the last motion is inward. Runs in the background. |
| `afb` | Bahtinov autofocus, **development**. Opens Tools > Focus Assistant > Bahtinov Mask, connects its focuser, then: read the "Now" score (average of `BAHT_READS` frames), test-move out `BAHT_PROBE_STEPS`, then secant steps toward score 0, at most `BAHT_MAX_ITER`, never more than `BAHT_MAX_TRAVEL` from the start. If the score doesn't change with focus it goes back to the start and stops. Log: `%LOCALAPPDATA%\ScopeFocuser\bahtinov_af.csv`. |
| `stop` | Stops a running `af`/`afb` job between steps (the box's STOP stops the motor as always). |
| `refocus` | `SharpCap.RunRefocus()` directly (needs an earlier scan, else SharpCap shows a dialog). |
| `status` | `running`/`idle` and the last log lines of the jobs. |
| `ping`, `reload` | Alive check; re-run the bridge file after an edit. |
| `menu a > b > c` | Run any menu entry by path, e.g. `menu tools > focus assistant > fwhm measurement`. Tool entries **toggle**. |
| `menumap` | Writes the full menu tree to `%LOCALAPPDATA%\ScopeFocuser\sharpcap_menu_map.txt`. |
| `menus`, `buttons`, `groups`, `toolstate` | Diagnostics: menu view models, every button on every SharpCap surface, titled elements, focus-tool open flags. |

Test from PowerShell on the laptop (localhost only):
```powershell
$c=New-Object Net.Sockets.TcpClient; $c.Connect("127.0.0.1",4032); $s=$c.GetStream(); $b=[Text.Encoding]::ASCII.GetBytes("status`n"); $s.Write($b,0,$b.Length); (New-Object IO.StreamReader($s)).ReadLine(); $c.Close()
```

## The method: getting at SharpCap when there is no scripting call
What was learned on 11-20, in the order it mattered:
1. **Ask SharpCap what it has.** `find_af_api.py` lists the scripting object's members by .NET reflection.
   It found `SharpCap.RunRefocus()` (a Task), `SharpCap.Focusers.SelectedFocuser.AscomFocuser` (the ASCOM
   Alpaca client: `Position`, `Move()`, `IsMoving`), and no Bahtinov or focus-scan call.
2. **The menu bar is data-bound.** `MainWindow` has a WPF `Menu` field `menuStrip`; its items are view
   models (`ParentMenuViewModel`, `ActionMenuItemViewModel`, `FocusScoresViewModel`, ...), not `MenuItem`s.
   - Read their properties **by reflection** (`RawText`, `Checked`, `SubItems`): IronPython attribute access
     returns empty values for them.
   - `SubItems` is an `ObservableCollection` that iterates as empty from IronPython: read it by `Count` and
     the `Item` indexer.
   - Sub-menus fill lazily: call `DropDownOpening()` first.
   - Run an entry with `CanExecute(None)` / `Execute(None)` on the UI thread (`Dispatcher`).
   - **Tool entries toggle.** `Checked` is True while a tool is active, even if its panel was closed. The
     bridge runs the entry only when unchecked; if checked but no panel shows, it toggles off and on.
3. **Tool panels may live outside the main window.** A docked tool in auto-hide/flyout or floating mode is
   its own WPF surface (`LayoutAnchorableFloatingWindowControl`, pop-ups). Search **every**
   `PresentationSource.CurrentSources` root, not just `Application.Current.Windows`.
4. **Buttons:** find by label (`Content`) and type, skip invisible ones (`IsVisible`), press with UI
   Automation (`UIElementAutomationPeer...GetPattern(Invoke).Invoke()`), which behaves like a mouse click.
   The focus-tool panel uses plain `Button`; the focuser box on the right uses `TButton` with the same labels
   (Refocus, Positive, Negative), so the type tells them apart. Group titles in the tool panel ("Go to",
   "Focus Scan", "Scores") are plain text, not group headers.
5. **State from the UI:** the tool's **Refocus** is enabled only after a successful scan; its **Stop** is
   enabled only while a scan or refocus runs. The Bahtinov score is the number right after the text "Now".
6. **Everything on SharpCap's UI thread**, and long jobs in a background thread that waits on the UI
   (frames take an exposure each: the Test Camera runs 8 s exposures).

Pitfalls seen: pressing Autofocus while a scan was running moved the focuser mid-scan and SharpCap aborted
("target position not reached within 60s"), now refused with `err busy`. RunRefocus without an earlier
scan pops "Automatic refocus uses the focus scan settings from your most recent successful focus scan".

## Focus Assistant tools (what the buttons are)
- **Multi-Star FWHM Measurement:** after its **Connect Focuser**: *Go to* [Best Focus ▾] [Refocus];
  *Focus Scan* [Positive] [Negative] [Stop] [Options…] [Help…]; *Scores* panel. Focus Scan Options set the
  number of steps and the step size; a scan must start out of focus on one side and cross best focus.
  Options also has "Move to best focus position when scan complete" and SharpCap's backlash setting (leave
  SharpCap's backlash at 0: the box already finishes every move inward).
- **Bahtinov Mask:** Scores panel (Now / Best / +/-), Reset, Show Best Frame, Connect Focuser. No automatic
  focusing of its own; the bridge's `afb` loop is ours.

## Open (D19/D20)
- `SCAN_PREOFFSET_STEPS` should be about half of the Focus Scan range (steps × step size in Options). Set it
  once the scan settings are chosen on stars.
- Bahtinov loop: slope sign, step sizes, `BAHT_DONE` and frame timing all need a real star with the mask.
- The box only sees the immediate reply; the end result shows in SharpCap (and `status`).

## SharpCap 4.1 menu map (SharpCap Pro 4.1.14310, from `menumap`, 11-20)
Entries marked *label* are section labels (disabled). `[sub]` = has a sub-menu. "(state)" = enabled
depends on camera/mount state.
- **File:** SharpCap Settings · Other Settings Profiles... [sub: Manage...] · Rescan for remote hardware · Exit
- **Cameras:** Rescan for Cameras · Close Camera · Reconnnect Camera (sic) · *DirectShow Cameras*: Integrated
  Camera · *ASCOM Cameras*: JustAHub Camera (32 bit), JustAHub Camera (64 bit), ASCOM OmniSim Camera, Camera
  V3 simulator · *Virtual Cameras*: Folder Monitor Camera · *Test Cameras*: Test Camera 1 (Deep Sky), Test
  Camera 2 (High Speed). (List depends on installed drivers; the SV705C appears here when connected.)
- **Capture:** Start Capture · Stop Capture (state) · Delete Last Capture (state) · Open Capture Folder... ·
  Capture Dark... · Capture Flat...
- **View:** Full Screen · Reset Control Order · Night Vision Colours · Two Monitor View · Show Notification
  History
- **Tools:** Histogram · Live Stacking (Deep Sky) · Live Solar/Lunar/Planetary Stacking and Enhancement ·
  Polar Align · Sensor Analysis · ADC Alignment · Pixel Value Readout · Plate Solve (Solve only) · Plate
  Solve and Resync (state) · Pixel Position/Click to Recenter · Deep Sky Image Annotation · Ghosted Image
  Alignment · Goto Image (state) · Goto Catalog Target/Co-ordinates (state) · Push To Assistant · Offset
  Plate Solve and Resync/PushTo Target Position · **Focus Assistant** [sub] · Seeing Monitor · Scintillation
  Seeing Monitor · Feature Tracking · Collimation (Experimental) · Solar/Lunar Framing Assistant
  (Experimental) · Stellar Photometry Estimation (Experimental)
  - **Focus Assistant:** Automatic Refocus · *Focus on Sun, Moon, Planets or Surfaces*: Contrast (Edge)
    Detection, Histogram Range (Brightness Range) Detection, Fourier Detail Detection · *Focus on Stars*:
    Multi-Star FWHM Measurement, Bahtinov Mask, FWHM Measurement
- **Sequencer:** Deep Sky Sequence Planner ... · Solar System Sequence Planner (Experimental)... · Lunar
  Mosaic Planner... (state) · Solar Mosaic Planner... (state) · Edit ... · Run ... · Run Current (state) ·
  Run Recent ... [sub]
- **Scripting:** Show Console · Run Script ... · Abort Running Script (state)
- **Help:** View Help · SharpCap Pro License · Check for Updates · Report a Bug · Show Log · Support Forum ·
  About

Ideas this opens up: plate-solve-and-resync from the box (Tools > Plate Solve and Resync), start/stop
capture or live stacking from the box, night-vision colours toggle, polar align.
