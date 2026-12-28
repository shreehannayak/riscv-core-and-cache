"""Prints the main results of a chip layout. Usage: python3 chip/summary.py first"""
import json, sys
tag = sys.argv[1]
m = json.load(open(f"chip/runs/{tag}/final/metrics.json"))
wanted = {
    "Gates and cells":              "design__instance__count",
    "Chip area (square microns)":   "design__die__area",
    "Cell area (square microns)":   "design__instance__area",
    "Power (watts)":                "power__total",
    "Factory rule errors: Magic":   "magic__drc_error__count",
    "Factory rule errors: KLayout": "klayout__drc_error__count",
    "Layout vs design errors":      "design__lvs_error__count",
    "Antenna problems":             "antenna__violating__nets",
    "Heavy wire warnings":          "design__max_cap_violation__count",
    "Slow edge warnings":           "design__max_slew_violation__count",
}
for label, key in wanted.items():
    print(f"{label:30} {m.get(key, 'not found')}")
for name, corner in [("normal", "nom_tt_025C_1v80"), ("worst case", "max_ss_100C_1v60")]:
    print(f"Setup spare time, {name:12} {m.get('timing__setup__ws__corner:' + corner, 'not found')}")
    print(f"Hold spare time, {name:13} {m.get('timing__hold__ws__corner:' + corner, 'not found')}")
