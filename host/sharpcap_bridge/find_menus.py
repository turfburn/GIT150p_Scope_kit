# List SharpCap's main-window menus (read-only), to find the Bahtinov tool's menu item (D20).
# Run INSIDE SharpCap's Scripting Console:
#   exec(open(r"<repo>\host\sharpcap_bridge\find_menus.py").read())
# Writes %LOCALAPPDATA%\ScopeFocuser\sharpcap_menus.txt and prints the matches for "bahtinov"/"focus".
# Looks at WPF menus, Windows Forms menus hosted in the window, and any element whose text mentions Bahtinov.
import clr
clr.AddReference("PresentationFramework")
clr.AddReference("PresentationCore")
clr.AddReference("WindowsBase")
clr.AddReference("System.Windows.Forms")
clr.AddReference("WindowsFormsIntegration")
import os
import System
from System.Windows import Application, LogicalTreeHelper, DependencyObject
from System.Windows.Media import VisualTreeHelper, Visual

lines = []
types = {}
seen = set()


def text_of(o):
    for attr in ("Header", "Content", "Text", "ToolTip", "Name"):
        try:
            v = getattr(o, attr)
        except Exception:
            continue
        if v is not None and isinstance(v, str) and v.strip():
            return attr, v
    return None, None


def winforms_items(items, depth):
    for it in items:
        try:
            lines.append("%sWF %s: %s" % ("  " * depth, it.GetType().Name, (it.Text or "").replace("&", "")))
        except Exception:
            continue
        try:
            winforms_items(it.DropDownItems, depth + 1)
        except Exception:
            pass


def winforms_control(ctl, depth):
    name = ctl.GetType().Name
    if "MenuStrip" in name or "ToolStrip" in name:
        lines.append("%sWF %s" % ("  " * depth, name))
        winforms_items(ctl.Items, depth + 1)
    try:
        for c in ctl.Controls:
            winforms_control(c, depth + 1)
    except Exception:
        pass


def visit(o, depth):
    try:
        key = o.GetHashCode()
    except Exception:
        return
    if key in seen or depth > 60:
        return
    seen.add(key)
    tn = o.GetType().Name
    types[tn] = types.get(tn, 0) + 1
    attr, txt = text_of(o)
    if txt and any(k in txt.lower() for k in ("bahtinov", "focus", "tools")):
        lines.append("%s%s %s=%r" % ("  " * min(depth, 20), tn, attr, txt))
    if tn == "WindowsFormsHost":
        try:
            winforms_control(o.Child, 1)
        except Exception as e:
            lines.append("WindowsFormsHost child error: %s" % e)
    kids = []
    if isinstance(o, DependencyObject):
        try:
            kids += list(LogicalTreeHelper.GetChildren(o))
        except Exception:
            pass
    if isinstance(o, Visual):
        try:
            for i in range(VisualTreeHelper.GetChildrenCount(o)):
                kids.append(VisualTreeHelper.GetChild(o, i))
        except Exception:
            pass
    for k in kids:
        if isinstance(k, DependencyObject):
            visit(k, depth + 1)


def run():
    for w in Application.Current.Windows:
        lines.append("== window: %s [%s]" % (w.Title, w.GetType().FullName))
        visit(w, 0)
        # Menus kept as fields on the window (WPF ContextMenu / WinForms strips not in the tree).
        for f in w.GetType().GetFields(System.Reflection.BindingFlags.NonPublic |
                                       System.Reflection.BindingFlags.Public |
                                       System.Reflection.BindingFlags.Instance):
            if "menu" in f.Name.lower() or "bahtinov" in f.Name.lower():
                lines.append("   field %s : %s" % (f.Name, f.FieldType.FullName))
    lines.append("== element types: " + ", ".join("%s %d" % kv for kv in sorted(types.items())))


Application.Current.Dispatcher.Invoke(System.Action(run))

folder = os.path.join(os.environ.get("LOCALAPPDATA", "."), "ScopeFocuser")
if not os.path.isdir(folder):
    os.makedirs(folder)
path = os.path.join(folder, "sharpcap_menus.txt")
f = open(path, "w")
f.write("\n".join(lines))
f.close()
print("Wrote %d lines to %s" % (len(lines), path))
for l in lines:
    if "bahtinov" in l.lower():
        print(l)
