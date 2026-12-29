"""Explains the slowest path of a layout. Usage: python3 chip/path.py branch"""
import glob
import re
import sys

report = glob.glob(f"chip/runs/{sys.argv[1]}/*stapostpnr*/max_ss_100C_1v60/max.rpt")[-1]
totals = {"logic gates": 0, "buffers": 0, "delay cells": 0, "wires": 0}
steps, names, started = [], [], False

for line in open(report):
    if line.startswith("Startpoint"):
        if started:
            break
        started = True
    if not started:
        continue
    if line.startswith(("Startpoint", "Endpoint")) or "slack" in line:
        print(" ".join(line.split())[:110])
    if "data arrival time" in line:
        started = "done"
    net = re.search(r"(\S+) \(net\)", line)
    if net and started is True and not re.match(r"_\d+_|net\d+|clknet|fanout", net[1]):
        names.append(net[1])
    pin = re.search(r"[\^v] (\S+)/(\w+) \(sky130_fd_sc_hd__(\w+)\)", line)
    numbers = re.findall(r"-?\d+\.\d+", line)
    if not pin or len(numbers) < 2 or started is not True:
        continue
    delay, cell = float(numbers[-2]), pin[3]
    if pin[2] not in ("X", "Y", "Q", "Q_N", "COUT", "SUM", "HI", "LO"):
        kind = "wires"
    elif "dly" in cell:
        kind = "delay cells"
    elif "buf" in cell or cell.startswith(("inv", "clkinv")):
        kind = "buffers"
    else:
        kind = "logic gates"
    totals[kind] += delay
    if kind != "wires":
        steps.append((delay, cell))

print("\nWhere the time goes (ns):")
for kind, value in totals.items():
    print(f"  {kind:12} {value:6.2f}")
print("\nSlowest steps:", ", ".join(f"{c} {d:.2f}" for d, c in sorted(steps, reverse=True)[:8]))
print("\nSignals passed:", ", ".join(dict.fromkeys(names)) or "none with readable names")