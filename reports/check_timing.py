"""Check Vivado 2025.2 routed reports. Run with Python 3 after run.tcl."""
from pathlib import Path
import math
import re
import sys

folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent


def report(name):
    return (folder / (name + ".rpt")).read_text(encoding="utf-8")


timing = report("routed_timing").split("Design Timing Summary", 1)[1]
row = timing.split("WNS(ns)", 1)[1].splitlines()[2].split()
if len(row) != 12:
    raise SystemExit("Unexpected Vivado timing table")
errors = []
for i, label in enumerate(("setup", "hold", "pulse width")):
    worst, total, failing, endpoints = row[4*i:4*i+4]
    print(f"{label}: {worst} ns worst slack, {failing}/{endpoints} failing")
    if (int(endpoints) <= 0 or int(failing) or
            not all(math.isfinite(float(x)) and float(x) >= 0 for x in (worst, total))):
        errors.append(label)

checks = re.findall(r"checking (\w+) \((\d+)\)", report("routed_checks"))
if not {"no_clock", "unconstrained_internal_endpoints", "no_input_delay",
        "no_output_delay"} <= {key for key, _ in checks}:
    errors.append("missing constraint checks")
errors.extend(key for key, count in checks if int(count))

route = report("route_status")

def nets(label):
    return int(re.search(label + r"\.+\s*:\s*(\d+)", route).group(1))


n = nets("routable nets")
if not n or nets("fully routed nets") != n or nets("nets with routing errors"):
    errors.append("routing")
if errors:
    raise SystemExit("FAIL: " + ", ".join(sorted(set(errors))))
print(f"PASS: {n} routable nets fully routed, constraint checks clear")
