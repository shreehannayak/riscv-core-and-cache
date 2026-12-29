"""Builds three versions of the chip and compares their timing."""
import json, os, subprocess
base = json.load(open("chip/config.json"))
for key in ["SYNTH_STRATEGY", "EXTRA_EXCLUDED_CELLS", "SIGNOFF_SDC_FILE"]:
    base.pop(key, None)   # start from the plain settings
fast = {"SYNTH_STRATEGY": "DELAY 1"}
nodelay = {**fast, "EXTRA_EXCLUDED_CELLS": ["sky130_fd_sc_hd__clkdlybuf*"]}
repair = {**nodelay, "RUN_POST_GRT_DESIGN_REPAIR": True,
          "DESIGN_REPAIR_MAX_SLEW_PCT": 40, "DESIGN_REPAIR_MAX_CAP_PCT": 40,
          "GRT_DESIGN_REPAIR_MAX_SLEW_PCT": 40, "GRT_DESIGN_REPAIR_MAX_CAP_PCT": 40}
early = {**nodelay, "DESIGN_REPAIR_MAX_SLEW_PCT": 40, "DESIGN_REPAIR_MAX_CAP_PCT": 40}
only = {"EXTRA_EXCLUDED_CELLS": nodelay["EXTRA_EXCLUDED_CELLS"]}
versions = {"nodelay_only": only, "nodelay_repair": early}
for tag, extra in versions.items():
    if os.path.exists(f"chip/runs/{tag}/final/metrics.json"):
        print("already built", tag, flush=True)
        continue
    path = f"chip/config_{tag}.json"
    json.dump({**base, **extra}, open(path, "w"), indent=2)
    with open(f"chip/runs/{tag}.txt", "w") as log:
        print("building", tag, flush=True)
        subprocess.run(["librelane", "--dockerized", "--run-tag", tag, "--overwrite", path],
                       stdout=log, stderr=log)
print(f"\n{'version':14}{'setup normal':>13}{'setup worst':>13}{'hold':>8}{'slow edges':>12}{'errors':>8}")
for tag in ["branch", "fast", "fast_nodelay", *versions]:
    p = f"chip/runs/{tag}/final/metrics.json"
    if not os.path.exists(p):
        print(f"{tag:14} did not finish, see chip/runs/{tag}.txt")
        continue
    m = json.load(open(p))
    errors = sum(m.get(k, 0) for k in ["magic__drc_error__count", "klayout__drc_error__count",
                                       "design__lvs_error__count", "antenna__violating__nets"])
    print(f"{tag:14}{m['timing__setup__ws__corner:nom_tt_025C_1v80']:13.2f}"
          f"{m['timing__setup__ws__corner:max_ss_100C_1v60']:13.2f}"
          f"{m['timing__hold__ws']:8.2f}{m['design__max_slew_violation__count']:12}{errors:8}")
