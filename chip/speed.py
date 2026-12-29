"""Lays out the pipeline without its improvements, to compare real speed.
Real time for a program = number of cycles x time per cycle."""
import json
import os
import re
import subprocess
from statistics import geometric_mean

PERIOD = 28                                   # clock used by the final timing check (ns)
VERSIONS = [("Basic", "speed_basic", 0, 0, "basic"),
            ("Forwarding", "speed_forwarding", 1, 0, "fwd"),
            ("Forwarding + 4 entries", "signoff", 1, 1, "fwd\\+pred")]

cycles = {key: [] for *_, key in VERSIONS}
for line in open("results/prediction.txt"):
    for key in cycles:
        cycles[key].append(int(re.search(rf"\s{key}=(\d+)", line)[1]))

for name, tag, forwarding, predict, _ in VERSIONS:
    if os.path.exists(f"chip/runs/{tag}/final/metrics.json"):
        print("already built", tag, flush=True)
        continue
    subprocess.run(["python3", "chip/make_core.py"], check=True, stdout=subprocess.DEVNULL)
    path = "chip/build/cpu_core.v"
    text = open(path).read()
    for old, new in [("parameter FORWARDING = 1", f"parameter FORWARDING = {forwarding}"),
                     ("parameter PREDICT    = 1", f"parameter PREDICT    = {predict}")]:
        assert text.count(old) == 1, old
        text = text.replace(old, new)
    open(path, "w").write(text)
    print("building", tag, flush=True)
    with open(f"chip/runs/{tag}.txt", "w") as log:
        subprocess.run(["librelane", "--dockerized", "--run-tag", tag, "--overwrite",
                        "chip/config.json"], stdout=log, stderr=log)
subprocess.run(["python3", "chip/make_core.py"], check=True, stdout=subprocess.DEVNULL)

print(f"\n{'version':24}{'ns per cycle':>13}{'cycles':>9}{'real time':>11}{'area mm2':>10}{'errors':>8}")
first = None
for name, tag, _, _, key in VERSIONS:
    p = f"chip/runs/{tag}/final/metrics.json"
    if not os.path.exists(p):
        print(f"{name:24} did not finish, see chip/runs/{tag}.txt")
        continue
    m = json.load(open(p))
    ns = PERIOD - m["timing__setup__ws__corner:max_ss_100C_1v60"]
    share = geometric_mean([a / b for a, b in zip(cycles[key], cycles["basic"])])
    first = first or ns * share
    errors = sum(m.get(k, 0) for k in ["magic__drc_error__count", "klayout__drc_error__count",
                                       "design__lvs_error__count", "antenna__violating__nets"])
    print(f"{name:24}{ns:13.1f}{100 * share:8.1f}%{100 * ns * share / first:10.1f}%"
          f"{m['design__die__area'] / 1e6:10.2f}{errors:8}")
print("\nWorst-case corner. Cycles and real time compared with the basic pipeline.")
