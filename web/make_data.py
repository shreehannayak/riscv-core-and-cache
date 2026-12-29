"""Turns the recorded pipeline traces into docs/data.js for the web page."""
import json
import re

PROGRAMS = {"fib": "Fibonacci", "copy": "Array copy", "sort": "Bubble sort"}
VERSIONS = ["basic", "fwd", "best"]
data = {}

for name, title in PROGRAMS.items():
    code = []
    for line in open(f"programs/{name}.hex"):
        if not line.strip():
            continue
        word, _, comment = line.partition("//")
        parts = re.split(r"\s{2,}", comment.strip(), maxsplit=1)
        code.append({"hex": word.strip(), "text": parts[0],
                     "note": parts[1] if len(parts) > 1 else ""})
    runs = {}
    for version in VERSIONS:
        rows = []
        for line in open(f"traces/view_{name}_{version}.txt"):
            rows.append([int(v) if v.lstrip("-").isdigit() else 0 for v in line.split()])
        runs[version] = rows
    data[name] = {"title": title, "code": code, "runs": runs}
    print(f"{title:12}", "  ".join(f"{v}={len(runs[v])}" for v in VERSIONS))

with open("docs/data.js", "w") as f:
    f.write("const DATA = " + json.dumps(data, separators=(",", ":")) + ";\n")
print("DATA READY in docs/data.js")
