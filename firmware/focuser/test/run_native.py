"""Build and run the native (laptop) unit/integration tests for firmware/focuser/lib/core.

    python firmware/focuser/test/run_native.py            all test_*.cpp
    python firmware/focuser/test/run_native.py planner    only files whose name contains "planner"

Compiler: zig c++ (pip install --user ziglang). Builds go to a temp dir (outside cloud-synced folders).
Also runs tools/breadcrumbs.py --check, so every STANDIN/UNCERTAIN/STUB tag stays registered.
"""
import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CORE = HERE.parent / "lib" / "core"
REPO = HERE.parents[2]


def main(filters):
    tests = sorted(HERE.glob("test_*.cpp"))
    if filters:
        tests = [t for t in tests if any(f in t.stem for f in filters)]
    srcs = [str(p) for p in sorted(CORE.glob("*.cpp"))]
    failed, blocked = [], []
    with tempfile.TemporaryDirectory(prefix="focuser-native-") as tmp:
        for t in tests:
            exe = pathlib.Path(tmp) / (t.stem + ".exe")
            cmd = [sys.executable, "-m", "ziglang", "c++", "-std=c++17", "-O1", "-g0", "-Wall", "-Wextra",
                   "-Wno-missing-field-initializers", f"-I{CORE}", f"-I{HERE}", str(t), *srcs, "-o", str(exe)]
            b = subprocess.run(cmd, capture_output=True, text=True)
            if b.returncode != 0:
                print(f"BUILD FAIL {t.name}\n{b.stderr[-3000:]}")
                failed.append(t.name)
                continue
            try:
                r = subprocess.run([str(exe)], capture_output=True, text=True, timeout=60)
            except OSError as e:  # e.g. WinError 4551: Windows Application Control blocked the new exe
                print(f"BLOCKED {t.name}: {e} (environment, not a test failure; rerun or ask IT)")
                blocked.append(t.name)
                continue
            print(r.stdout.rstrip())
            if r.returncode != 0:
                print(r.stderr[-2000:])
                failed.append(t.name)
    bc = subprocess.run([sys.executable, str(REPO / "tools" / "breadcrumbs.py"), "--check"],
                        capture_output=True, text=True)
    print(bc.stdout.rstrip() or bc.stderr.rstrip())
    if bc.returncode != 0:
        failed.append("breadcrumbs")
    print(f"\n{len(tests)} test files, {len(failed)} failed{': ' + ', '.join(failed) if failed else ''}"
          + (f", {len(blocked)} blocked by policy: {', '.join(blocked)}" if blocked else ""))
    return 1 if failed else (2 if blocked else 0)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
