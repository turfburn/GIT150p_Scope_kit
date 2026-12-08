# Find SharpCap's real autofocus / Bahtinov scripting calls (U19, D19/D20).
# IronPython 2.7: run INSIDE SharpCap (Scripting > Show Console, then File > Open this file and Run,
# or paste it into the console). Read-only: lists members, calls nothing.
#
# Writes %LOCALAPPDATA%\ScopeFocuser\sharpcap_api.txt (outside cloud-synced folders) and prints a short summary.
import clr
clr.AddReference("System")
import System
import os

KEYS = ("focus", "bahtinov", "tool", "autof", "script", "menu", "command", "run")
out = []
seen = set()


def members(obj):
    try:
        t = obj.GetType()
    except Exception:
        return []
    res = []
    flags = System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.Instance | \
        System.Reflection.BindingFlags.Static
    for m in t.GetMembers(flags):
        res.append((str(m.MemberType), m.Name, str(m)))
    return res


def walk(path, obj, depth):
    if obj is None or depth > 3:
        return
    try:
        key = (path.split(".")[-1], obj.GetType().FullName)
    except Exception:
        return
    if key in seen:
        return
    seen.add(key)
    out.append("== %s  [%s]" % (path, obj.GetType().FullName))
    for kind, name, sig in members(obj):
        low = name.lower()
        hit = any(k in low for k in KEYS)
        if depth == 0 or hit:
            out.append("   %-8s %s" % (kind, sig))
        if kind == "Property" and hit and depth < 3:
            try:
                child = getattr(obj, name)
            except Exception:
                child = None
            if child is not None and not isinstance(child, (str, int, float, bool)):
                walk(path + "." + name, child, depth + 1)


walk("SharpCap", SharpCap, 0)
for extra in ("Focusers", "SelectedCamera", "Focusers.SelectedFocuser"):
    obj = SharpCap
    try:
        for p in extra.split("."):
            obj = getattr(obj, p)
        walk("SharpCap." + extra, obj, 1)
    except Exception as e:
        out.append("== SharpCap.%s: %s" % (extra, e))

# Global names in the script session (some forum scripts call a bare autofocus()).
try:
    import __main__
    g = [n for n in dir(__main__) if any(k in n.lower() for k in KEYS)]
    out.append("== globals: " + ", ".join(g))
except Exception as e:
    out.append("== globals: %s" % e)

folder = os.path.join(os.environ.get("LOCALAPPDATA", "."), "ScopeFocuser")
if not os.path.isdir(folder):
    os.makedirs(folder)
path = os.path.join(folder, "sharpcap_api.txt")
f = open(path, "w")
f.write("\n".join(out))
f.close()
print("Wrote %d lines to %s" % (len(out), path))
for line in out:
    if "focus" in line.lower() or "bahtinov" in line.lower():
        print(line)
