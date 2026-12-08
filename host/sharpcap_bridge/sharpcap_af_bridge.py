# SharpCap autofocus bridge. Runs INSIDE SharpCap (SharpCap 4.1 = IronPython 3; also fine on 2.7).
#
# Load it from SharpCap's Scripting Console:
#   exec(open(r"<repo>\host\sharpcap_bridge\sharpcap_af_bridge.py").read())
# or add it to SharpCap's startup scripts (Settings > Startup Scripts).
#
# Listens on 127.0.0.1:4032 for one newline-terminated command per connection from the pad-link
# client (host/padlink_client.py), and replies one line, "ok <text>" or "err <text>". The box shows the reply.
#   "af"   Autofocus (box: "Autofocus via SharpCap"). Opens Tools > Focus Assistant > Multi-Star FWHM Measurement,
#          connects its focuser, then: if its Refocus button is enabled (a scan succeeded earlier this session),
#          runs Refocus; otherwise moves the focuser OUT by SCAN_PREOFFSET_STEPS and presses Focus Scan > Negative,
#          so the scan sweeps inward through focus. Runs in the background; progress prints in SharpCap's console.
#   "afb"  Bahtinov autofocus, DEVELOPMENT (box: "Bahtinov"). Opens Tools > Focus Assistant > Bahtinov Mask and
#          drives the focuser from the tool's "Now" score (secant steps toward score 0). Log: bahtinov_af.csv.
#   "stop" stops a running af/afb sequence (the focuser's own STOP still works as always).
#   Diagnostics: ping, reload, menus, menumap, menu <a > b > c>, buttons.
# How this works and the full menu map: docs/design/sharpcap_bridge.md.
import clr
clr.AddReference("System")
import threading
import System
from System.Net import IPAddress
from System.Net.Sockets import TcpListener
from System.Text import Encoding

PORT = 4032  # STANDIN(D19): must match BRIDGE_PORT in host/padlink_client.py
BRIDGE_PATH = (r"C:/path/to/gti150p-scope-kit"
               r"\host\sharpcap_bridge\sharpcap_af_bridge.py")  # for "reload"; edit if the repo moves

# STANDIN(D19): Autofocus pre-offset in focuser (Alpaca) steps, 1 step = 5.28 um. Should be about half of SharpCap's
# Focus Scan range (Options: steps x step size), so the inward scan starts outside focus and crosses it.
SCAN_PREOFFSET_STEPS = 60
# STANDIN(D20): Bahtinov loop. Score is SharpCap's Bahtinov "Now" value (pixels; 0 = in focus).
BAHT_PROBE_STEPS = 20       # first test move (out) to learn the score's slope
BAHT_MAX_TRAVEL = 200       # never further than this from the start position
BAHT_DONE = 0.15            # |score| below this = done
BAHT_MAX_ITER = 8
BAHT_READS = 3              # score readings averaged per point (one per new frame)

_state = {"task": None, "job": None, "cancel": False}


def _refocus():
    try:
        foc = SharpCap.Focusers.SelectedFocuser
    except Exception:
        foc = None
    if foc is None:
        return "err no focuser selected in SharpCap"
    t = _state["task"]
    if t is not None and not t.IsCompleted:
        return "err refocus already running"
    try:
        _state["task"] = SharpCap.RunRefocus()
    except Exception as e:
        return "err refocus failed: " + str(e)
    return "ok refocus started"


def _run_menu(path):
    """Run a SharpCap menu entry by its path, e.g. ["Tools", "Focus Assistant", "Bahtinov Mask"].
    SharpCap 4.1's menu bar is data-bound: each entry is a view model (MenuItemViewModel) with SubItems and an
    ICommand-style Execute(). Found 11-20 with the bridge's "menus" command. Same effect as clicking the entry."""
    clr.AddReference("PresentationFramework")
    from System.Windows import Application
    result = {"text": "err menu bar not found", "vm": None}

    def find():
        items = _menu_roots()
        if not items:
            return
        vm = None
        for name in path:
            vm = None
            for it in items:
                if _vm_text(it).lower() == name.lower():
                    vm = it
                    break
            if vm is None:
                result["text"] = "err menu entry '%s' not found" % name
                return
            _open_vm(vm)
            items = _vm_children(vm)
        try:
            if not vm.CanExecute(None):
                result["text"] = "err '%s' is disabled right now" % path[-1]
                return
        except Exception:
            pass
        result["vm"] = vm
        result["text"] = "ok opening " + " > ".join(path)

    def press():
        try:
            result["vm"].Execute(None)
        except Exception as e:
            print("sharpcap_af_bridge: %s failed: %s" % (path[-1], e))

    disp = Application.Current.Dispatcher
    disp.Invoke(System.Action(find))
    if result["vm"] is not None:
        disp.BeginInvoke(System.Action(press))  # a tool window may open: don't wait for it
    return result["text"]


def _prop(vm, name):
    """Read a .NET property by reflection (IronPython attribute access returns nothing for these view models)."""
    t = vm.GetType()
    while t is not None:
        pi = t.GetProperty(name, System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.NonPublic |
                           System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.DeclaredOnly)
        if pi is not None:
            try:
                return pi.GetValue(vm, None)
            except Exception:
                return None
        t = t.BaseType
    return None


def _vm_text(vm):
    for k in ("RawText", "Text", "Header", "Name"):
        v = _prop(vm, k)
        if v is not None and str(v).strip():
            return str(v).replace("_", "").replace("&", "").strip()
    return ""


def _vm_children(vm):
    for k in ("SubItems", "Items", "Children"):
        v = _prop(vm, k)
        if v is not None:
            res = []
            try:
                n = int(_prop(v, "Count") or 0)
                item = v.GetType().GetProperty("Item")
                for idx in range(n):
                    res.append(item.GetValue(v, System.Array[System.Object]([System.Int32(idx)])))
            except Exception as e:
                print("sharpcap_af_bridge: menu read failed: %s" % e)
            return res
    return []


def _menu_roots():
    """SharpCap 4.1 menu bar: WPF Menu field 'menuStrip' whose items are view models (ParentMenuViewModel ...)."""
    clr.AddReference("PresentationFramework")
    from System.Windows import Application
    roots = []
    flags = (System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Public |
             System.Reflection.BindingFlags.Instance)
    for w in Application.Current.Windows:
        f = w.GetType().GetField("menuStrip", flags)
        menu = f.GetValue(w) if f is not None else None
        if menu is not None:
            roots += list(menu.Items)
    return roots


def _open_vm(vm):
    """Fill a lazily built menu view model, as opening the menu would (DropDownOpening)."""
    for m in vm.GetType().GetMethods():
        if m.Name == "DropDownOpening":
            n = len(m.GetParameters())
            try:
                if n == 0:
                    m.Invoke(vm, None)
                elif n == 2:
                    m.Invoke(vm, System.Array[System.Object]([None, System.EventArgs.Empty]))
                else:
                    m.Invoke(vm, System.Array[System.Object]([None] * n))
            except Exception:
                pass
            return


def _menu_report():
    clr.AddReference("PresentationFramework")
    from System.Windows import Application
    out = []

    def sigs(vm):
        res = []
        for m in vm.GetType().GetMethods():
            if m.Name in ("DropDownOpening", "FindByAction", "Execute", "CanExecute"):
                res.append(str(m))
        return res

    def walk(items, depth):
        for vm in items:
            _open_vm(vm)
            kids = _vm_children(vm)
            out.append("%s%s<%s>(%d)" % ("." * depth, _vm_text(vm), vm.GetType().Name, len(kids)))
            if kids and depth < 2:
                walk(kids, depth + 1)

    def run():
        roots = _menu_roots()
        if roots:
            out.append("SIGS " + " ; ".join(sigs(roots[0])))
        walk(roots, 0)

    Application.Current.Dispatcher.Invoke(System.Action(run))
    return "ok " + " | ".join(out)


def _button_report():
    """Diagnostics: every enabled/disabled button (and checkbox) in SharpCap's windows, with its text."""
    clr.AddReference("PresentationFramework")
    clr.AddReference("PresentationCore")
    from System.Windows import Application, DependencyObject
    from System.Windows.Media import VisualTreeHelper
    from System.Windows.Controls.Primitives import ButtonBase
    out = []

    def label(b):
        for k in ("Content", "ToolTip", "Name"):
            v = _prop(b, k)
            if v is not None and isinstance(v, str) and v.strip():
                return v.strip()
            if v is not None and not isinstance(v, str):
                t = _prop(v, "Text")
                if t:
                    return str(t)
        return ""

    def walk(o, depth):
        if depth > 80:
            return
        if isinstance(o, ButtonBase):
            out.append("%s%s%s" % (o.GetType().Name + ":", label(o), "" if o.IsEnabled else " (disabled)"))
        try:
            n = VisualTreeHelper.GetChildrenCount(o)
        except Exception:
            return
        for k in range(n):
            c = VisualTreeHelper.GetChild(o, k)
            if isinstance(c, DependencyObject):
                walk(c, depth + 1)

    def run():
        for r in _roots():
            out.append("== " + str(_prop(r, "Title") or r.GetType().Name))
            walk(r, 0)

    Application.Current.Dispatcher.Invoke(System.Action(run))
    return "ok " + " | ".join(o for o in out if o.split(":", 1)[-1].strip() or o.startswith("=="))


def _menu_map_file():
    clr.AddReference("PresentationFramework")
    import os
    from System.Windows import Application
    out = []

    def walk(items, depth):
        for vm in items:
            _open_vm(vm)
            kids = _vm_children(vm)
            kind = vm.GetType().Name
            txt = _vm_text(vm)
            if kind == "MenuSeparatorViewModel":
                out.append("%s----" % ("  " * depth))
                continue
            try:
                en = "" if vm.CanExecute(None) else "  (disabled now)"
            except Exception:
                en = ""
            out.append("%s%s  [%s]%s" % ("  " * depth, txt, kind, en))
            if kids:
                walk(kids, depth + 1)

    Application.Current.Dispatcher.Invoke(System.Action(lambda: walk(_menu_roots(), 0)))
    folder = os.path.join(os.environ.get("LOCALAPPDATA", "."), "ScopeFocuser")
    if not os.path.isdir(folder):
        os.makedirs(folder)
    path = os.path.join(folder, "sharpcap_menu_map.txt")
    f = open(path, "w", encoding="utf-8")
    f.write("\n".join(out))
    f.close()
    return "ok %d entries -> %s" % (len(out), path)


# ---------------------------------------------------------------- UI helpers (SharpCap's WPF window)
def _ui(fn):
    """Run fn on SharpCap's UI thread and return its result."""
    clr.AddReference("PresentationFramework")
    from System.Windows import Application
    box = {}

    def run():
        try:
            box["v"] = fn()
        except Exception as e:
            box["e"] = e
    Application.Current.Dispatcher.Invoke(System.Action(run))
    if "e" in box:
        raise box["e"]
    return box.get("v")


def _descendants(root):
    clr.AddReference("PresentationCore")
    from System.Windows import DependencyObject
    from System.Windows.Media import VisualTreeHelper
    stack = [root]
    while stack:
        o = stack.pop()
        yield o
        try:
            n = VisualTreeHelper.GetChildrenCount(o)
        except Exception:
            continue
        for k in range(n - 1, -1, -1):
            c = VisualTreeHelper.GetChild(o, k)
            if isinstance(c, DependencyObject):
                stack.append(c)


def _roots():
    """Every WPF surface SharpCap has on screen: its windows AND pop-up surfaces. A docked tool panel in
    auto-hide (flyout) mode lives in its own pop-up, outside the main window's tree (found 11-20)."""
    clr.AddReference("PresentationCore")
    from System.Windows import PresentationSource
    roots = []
    for src in PresentationSource.CurrentSources:
        try:
            if src.RootVisual is not None:
                roots.append(src.RootVisual)
        except Exception:
            pass
    return roots or [_main_window()]


def _all_descendants():
    for r in _roots():
        for e in _descendants(r):
            yield e


def _main_window():
    clr.AddReference("PresentationFramework")
    from System.Windows import Application
    for w in Application.Current.Windows:
        if str(w.GetType().FullName).endswith("MainWindow"):
            return w
    return Application.Current.MainWindow


def _label(e):
    for k in ("Content", "Text", "Header"):
        v = _prop(e, k)
        if v is None:
            continue
        if isinstance(v, str):
            return v.replace("_", "").strip()
        t = _prop(v, "Text")
        if t:
            return str(t).strip()
    return ""


def _group(header):
    """First element whose Header is `header` (GroupBox etc.), on the UI thread."""
    for e in _descendants(_main_window()):
        h = _prop(e, "Header")
        if h is None:
            continue
        if not isinstance(h, str):
            h = _prop(h, "Text") or _prop(h, "Content")
            if not isinstance(h, str):
                continue
        if h.replace("_", "").strip().lower() == header.lower():
            return e
    return None


def _button(text, kind=None):
    """First button labelled `text`. kind="Button" = SharpCap's docked focus-tool panel (Multi-Star FWHM, Bahtinov);
    the focuser box on the right uses "TButton" for its own Refocus/Positive/Negative, so the type tells them apart."""
    clr.AddReference("PresentationFramework")
    from System.Windows.Controls.Primitives import ButtonBase
    for e in _all_descendants():
        if isinstance(e, ButtonBase) and e.IsVisible and _label(e).lower() == text.lower():
            if kind is None or e.GetType().Name == kind:
                return e
    return None


def _press(btn):
    """Press a WPF button like a mouse click (UI Automation Invoke). UI thread."""
    clr.AddReference("PresentationCore")
    clr.AddReference("UIAutomationProvider")
    from System.Windows.Automation.Peers import UIElementAutomationPeer, PatternInterface
    peer = UIElementAutomationPeer.CreatePeerForElement(btn)
    inv = peer.GetPattern(PatternInterface.Invoke) if peer is not None else None
    if inv is None:
        raise Exception("button '%s' can't be invoked" % _label(btn))
    inv.Invoke()


def _wait_ui(pred, timeout_s, what):
    import time
    t0 = time.time()
    while time.time() - t0 < timeout_s:
        if _state["cancel"]:
            raise Exception("stopped")
        if _ui(pred):
            return
        time.sleep(0.3)
    raise Exception("timed out waiting for " + what)


def _menu_vm(path):
    """The view model of a menu entry (UI thread), or None."""
    items = _menu_roots()
    vm = None
    for name in path:
        vm = None
        for it in items:
            if _vm_text(it).lower() == name.lower():
                vm = it
                break
        if vm is None:
            return None
        _open_vm(vm)
        items = _vm_children(vm)
    return vm


def _open_tool(menu_path, ready):
    """Open a Focus Assistant tool (if not open) and connect its focuser (if offered).
    The tool menu entries are TOGGLES (11-20: running one while its tool is open closes it), so run the entry only
    when its Checked flag is off. The panel can take a frame to appear (8 s exposures on the Test Camera)."""
    import time
    shown = lambda: ready() or _button("Connect Focuser") is not None
    is_open = _ui(lambda: bool(_prop(_menu_vm(menu_path), "Checked")))
    if is_open and not _ui(shown):
        # Checked but its panel was closed (11-20): toggle it off, then on again below.
        _run_menu(menu_path)
        time.sleep(1.5)
        is_open = _ui(lambda: bool(_prop(_menu_vm(menu_path), "Checked")))
    if not is_open:
        r = _run_menu(menu_path)
        if not r.startswith("ok"):
            raise Exception(r)
    _wait_ui(lambda: ready() or _button("Connect Focuser") is not None, 30, menu_path[-1])
    if _ui(lambda: _button("Connect Focuser") is not None):
        _ui(lambda: _press(_button("Connect Focuser")))
    _wait_ui(ready, 30, menu_path[-1] + " focuser controls")


# ---------------------------------------------------------------- focuser (SharpCap's ASCOM/Alpaca client)
def _focuser():
    f = SharpCap.Focusers.SelectedFocuser
    if f is None:
        raise Exception("no focuser selected in SharpCap")
    return f.AscomFocuser


def _move_to(pos):
    import time
    foc = _focuser()
    foc.Move(int(pos))
    t0 = time.time()
    time.sleep(0.3)
    while foc.IsMoving:
        if time.time() - t0 > 60:
            raise Exception("focuser move timed out")
        time.sleep(0.2)
    return int(foc.Position)


# ---------------------------------------------------------------- jobs (background threads)
def _log(msg):
    import time
    print("sharpcap_af_bridge: " + msg)
    _state.setdefault("log", []).append(time.strftime("%H:%M:%S ") + msg)
    del _state["log"][:-12]


def _start_job(name, fn):
    j = _state["job"]
    if j is not None and j.is_alive():
        return "err %s already running (send stop)" % _state.get("job_name", "a job")
    _state["cancel"] = False
    _state["job_name"] = name

    def wrap():
        try:
            fn()
        except Exception as e:
            _log("%s: %s" % (name, e))
    t = threading.Thread(target=wrap)
    t.daemon = True
    _state["job"] = t
    t.start()
    return None


def _af_job():
    # Tool panel after "Connect Focuser": Go to [Best Focus v][Refocus]  Focus Scan [Positive][Negative][Stop]...
    fs_ready = lambda: _button("Negative", "Button") is not None
    _open_tool(["Tools", "Focus Assistant", "Multi-Star FWHM Measurement"], fs_ready)
    if _ui(_scan_running):
        raise Exception("a focus scan / refocus is already running in SharpCap")
    refocus_ok = _ui(lambda: (lambda b: b is not None and b.IsEnabled)(_button("Refocus", "Button")))
    if refocus_ok:
        _log("autofocus: earlier scan found, running Refocus")
        _ui(lambda: _press(_button("Refocus", "Button")))
        return
    if not _ui(lambda: (lambda b: b is not None and b.IsEnabled)(_button("Negative", "Button"))):
        raise Exception("Focus Scan is not available right now (camera running? focuser connected?)")
    start = int(_focuser().Position)
    _log("autofocus: no earlier scan; moving out %d steps from %d, then Focus Scan inward"
         % (SCAN_PREOFFSET_STEPS, start))
    _move_to(start + SCAN_PREOFFSET_STEPS)
    if _state["cancel"]:
        raise Exception("stopped")
    _ui(lambda: _press(_button("Negative", "Button")))
    _log("autofocus: Focus Scan started (Negative = inward)")


def _scan_running():
    """UI thread: the focus tool's own Stop button is enabled only while a scan / refocus runs (11-20)."""
    b = _button("Stop", "Button")
    return b is not None and b.IsEnabled


def _af():
    # Quick refusal while SharpCap is already scanning: pressing Autofocus mid-scan once moved the focuser and made
    # SharpCap abort its scan ("target position not reached within 60s", 11-20).
    try:
        if _ui(_scan_running):
            return "err busy: a focus scan is already running"
    except Exception:
        pass
    err = _start_job("autofocus", _af_job)
    return err or "ok autofocus: Refocus if a scan exists, else Focus Scan"


def _exposure_s():
    try:
        c = SharpCap.SelectedCamera.Controls.Exposure
        for k in ("ExposureMs",):
            v = _prop(c, k)
            if v:
                return float(v) / 1000.0
        v = float(c.Value)
        return v / 1000.0 if v > 60 else v  # Value is ms on most cameras
    except Exception:
        return 2.0


def _bahtinov_score():
    """SharpCap Bahtinov tool 'Scores' panel: TextBlocks 'Now', value, 'Best', value ... -> float(Now)."""
    clr.AddReference("PresentationFramework")
    from System.Windows.Controls import TextBlock

    def read():
        texts = [str(e.Text).strip() for e in _all_descendants() if isinstance(e, TextBlock) and e.Text]
        for k, t in enumerate(texts):
            if t.lower() == "now" and k + 1 < len(texts):
                return float(texts[k + 1])
        return None
    return _ui(read)


def _bahtinov_measure():
    """Average BAHT_READS scores, one per new frame (frames assumed every exposure + 0.5 s)."""
    import time
    wait = max(1.0, _exposure_s() + 0.5)
    time.sleep(wait * 1.5)  # let a frame taken after the move arrive
    vals = []
    for _ in range(BAHT_READS):
        if _state["cancel"]:
            raise Exception("stopped")
        v = _bahtinov_score()
        if v is not None:
            vals.append(v)
        time.sleep(wait)
    if not vals:
        raise Exception("no Bahtinov score (is the tool showing a star with the mask?)")
    return sum(vals) / len(vals)


def _bahtinov_job():
    import os
    import time
    ready = lambda: _button("Reset", "Button") is not None and _button("Connect Focuser") is None
    _open_tool(["Tools", "Focus Assistant", "Bahtinov Mask"], ready)
    folder = os.path.join(os.environ.get("LOCALAPPDATA", "."), "ScopeFocuser")
    if not os.path.isdir(folder):
        os.makedirs(folder)
    log = open(os.path.join(folder, "bahtinov_af.csv"), "a")
    log.write("# %s start\nstep,pos,score\n" % time.strftime("%Y-%m-%d %H:%M:%S"))

    def point(k, pos):
        sc = _bahtinov_measure()
        log.write("%d,%d,%.4f\n" % (k, pos, sc))
        log.flush()
        _log("bahtinov: step %d pos %d score %.3f" % (k, pos, sc))
        return sc

    try:
        start = int(_focuser().Position)
        p0, s0 = start, point(0, start)
        if abs(s0) < BAHT_DONE:
            _log("bahtinov: already in focus")
            return
        p1 = _move_to(start + BAHT_PROBE_STEPS)
        s1 = point(1, p1)
        for k in range(2, BAHT_MAX_ITER + 2):
            if abs(s1) < BAHT_DONE:
                _log("bahtinov: done at %d (score %.3f)" % (p1, s1))
                return
            if p1 == p0 or abs(s1 - s0) < 1e-3:
                _move_to(start)
                raise Exception("score doesn't change with focus; back at the start position")
            slope = (s1 - s0) / float(p1 - p0)
            target = int(round(p1 - s1 / slope))
            target = max(start - BAHT_MAX_TRAVEL, min(start + BAHT_MAX_TRAVEL, target))
            p0, s0 = p1, s1
            p1 = _move_to(target)
            s1 = point(k, p1)
        _log("bahtinov: stopped after %d steps at %d (score %.3f)" % (BAHT_MAX_ITER, p1, s1))
    finally:
        log.close()


def _bahtinov():
    err = _start_job("bahtinov focus", _bahtinov_job)
    return err or "ok Bahtinov focus started (dev)"


def handle(cmd):
    cmd = cmd.strip().lower()
    if cmd == "af":
        return _af()
    if cmd == "afb":
        return _bahtinov()
    if cmd == "groups":  # diagnostics: every element with a Header (GroupBox etc.) in the main window
        def g():
            out = []
            for e in _descendants(_main_window()):
                h = _prop(e, "Header")
                if h is None:
                    continue
                txt = h if isinstance(h, str) else (_prop(h, "Text") or _prop(h, "Content") or h.GetType().Name)
                out.append("%s:%s" % (e.GetType().Name, txt))
            return out
        try:
            return "ok " + " | ".join(str(x) for x in _ui(g))
        except Exception as e:
            return "err groups: " + str(e)
    if cmd == "toolstate":  # diagnostics: Checked flag of the focus-tool menu entries
        def ts():
            out = []
            for name in ("Multi-Star FWHM Measurement", "Bahtinov Mask", "FWHM Measurement"):
                vm = _menu_vm(["Tools", "Focus Assistant", name])
                out.append("%s checked=%s" % (name, None if vm is None else _prop(vm, "Checked")))
            return " | ".join(out)
        try:
            return "ok " + _ui(ts)
        except Exception as e:
            return "err toolstate: " + str(e)
    if cmd == "status":  # last log lines (af / afb progress)
        j = _state.get("job")
        return "ok %s | %s" % ("running" if j is not None and j.is_alive() else "idle", " | ".join(_state.get("log", [])))
    if cmd == "stop":
        _state["cancel"] = True
        return "ok stopping"
    if cmd == "refocus":  # SharpCap.RunRefocus() directly (needs an earlier scan)
        return _refocus()
    if cmd == "ping":
        return "ok bridge"
    if cmd == "reload":  # re-run this file (after an edit) without touching SharpCap's console; localhost only
        def later():
            import time
            time.sleep(0.5)
            try:
                exec(open(BRIDGE_PATH).read(), globals())
            except Exception as e:
                print("sharpcap_af_bridge: reload failed: %s" % e)
        threading.Thread(target=later).start()
        return "ok reloading"
    if cmd == "buttons":  # diagnostics
        try:
            return _button_report()
        except Exception as e:
            return "err buttons: " + str(e)
    if cmd.startswith("menu "):  # run any menu entry (tool entries TOGGLE): "menu tools > focus assistant > ..."
        try:
            return _run_menu([x.strip() for x in cmd[5:].split(">")])
        except Exception as e:
            return "err menu: " + str(e)
    if cmd == "menumap":  # full menu tree (all levels) to %LOCALAPPDATA%\ScopeFocuser\sharpcap_menu_map.txt
        try:
            return _menu_map_file()
        except Exception as e:
            return "err menumap: " + str(e)
    if cmd == "menus":  # diagnostics: what the menu bar holds (items, their types and sub-items)
        try:
            return _menu_report()
        except Exception as e:
            return "err menus: " + str(e)
    return "err unknown command"


def _serve(listener):
    while True:
        try:
            client = listener.AcceptTcpClient()
        except Exception:
            break  # listener stopped
        try:
            client.ReceiveTimeout = 2000
            stream = client.GetStream()
            buf = System.Array.CreateInstance(System.Byte, 256)
            data = ""
            while "\n" not in data and len(data) < 256:
                n = stream.Read(buf, 0, 256)
                if n <= 0:
                    break
                data += Encoding.ASCII.GetString(buf, 0, n)
            line = data.split("\n")[0]
            reply = handle(line) if line.strip() else "err empty"
            out = Encoding.ASCII.GetBytes(reply.replace("\n", " ") + "\n")
            stream.Write(out, 0, out.Length)
        except Exception:
            pass
        finally:
            try:
                client.Close()
            except Exception:
                pass


# Loading the script again replaces the old listener instead of failing on a busy port.
_old = globals().get("_scopefocuser_bridge")  # the console keeps globals between exec() runs
if _old is not None:
    try:
        _old.Stop()
    except Exception:
        pass

_listener = TcpListener(IPAddress.Parse("127.0.0.1"), PORT)
try:
    _listener.Start()
except Exception as e:
    print("sharpcap_af_bridge: port %d busy (%s). Close the other copy or restart SharpCap." % (PORT, e))
else:
    _scopefocuser_bridge = _listener
    _t = threading.Thread(target=_serve, args=(_listener,))
    _t.daemon = True
    _t.start()
    print("sharpcap_af_bridge listening on 127.0.0.1:%d (af = Refocus or Focus Scan, afb = Bahtinov dev)" % PORT)
