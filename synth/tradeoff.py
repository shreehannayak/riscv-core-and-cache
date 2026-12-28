"""Headline experiment: what does each saved cycle cost in hardware?"""
import re
import subprocess
from statistics import geometric_mean
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

FILES = ["alu", "control", "immgen", "regfile", "hazard", "forward", "bpred", "cpu_pipe"]
SOURCES = "synth/mem_stub.v " + " ".join(f"rtl/{f}.v" for f in FILES)

# name, FORWARDING, PREDICT, BP_BITS (entries = 2^BP_BITS)
VERSIONS = [("Basic", 0, 0, 1), ("Forwarding", 1, 0, 1),
            ("2 entries", 1, 1, 1), ("4 entries", 1, 1, 2),
            ("8 entries", 1, 1, 3), ("64 entries", 1, 1, 6)]


def last_number(pattern, text):
    return int(re.findall(pattern, text)[-1])


def synthesize(name, forwarding, predict, bits):
    """Build one version from gates. Returns transistors, flip-flops, gate depth."""
    script = "; ".join([
        f"read_verilog -sv {SOURCES}",
        f"chparam -set FORWARDING {forwarding} -set PREDICT {predict} -set BP_BITS {bits} cpu_pipe",
        "synth -top cpu_pipe -flatten",
        "dfflegalize -cell $_DFF_P_ 01",
        "opt_clean",
        "abc -g cmos4",
        "opt_clean",
        "stat -tech cmos",
        "ltp -noff",
    ])
    log = f"synth/{name.replace(' ', '_')}.log"
    subprocess.run(["yosys", "-q", "-l", log, "-p", script], check=True)
    text = open(log).read()
    return (last_number(r"number of transistors:\s+(\d+)", text),
            last_number(r"\$_DFF_P_\s+(\d+)", text),
            last_number(r"length=(\d+)", text))


def read_cycles():
    """Read the measured cycles for every version and program."""
    cycles = {v[0]: {} for v in VERSIONS}
    for line in open("results/prediction.txt"):
        m = re.search(r"programs/(\w+)\.hex\s+basic=(\d+)\s+fwd=(\d+)", line)
        cycles["Basic"][m[1]], cycles["Forwarding"][m[1]] = int(m[2]), int(m[3])
    for line in open("results/predictor_size.txt"):
        program = re.search(r"programs/(\w+)\.hex", line)[1]
        for entries, value in re.findall(r"(\d+)=(\d+)", line):
            cycles[f"{entries} entries"][program] = int(value)
    return cycles


def draw(rows):
    fig, ax = plt.subplots(figsize=(8, 4.8))
    x = [r[1] / 1000 for r in rows]
    y = [r[4] for r in rows]
    ax.plot(x, y, color="#257de0", linewidth=2, marker="o", markersize=8)
    offsets = {"Basic": (12, 0, "left"), "Forwarding": (12, 0, "left"),
               "2 entries": (4, 14, "left"), "4 entries": (-8, -20, "center"),
               "8 entries": (14, -20, "left"), "64 entries": (0, -20, "center")}
    for name, a, b in zip([r[0] for r in rows], x, y):
        dx, dy, side = offsets[name]
        ax.annotate(name, (a, b), xytext=(dx, dy), textcoords="offset points",
                    ha=side, va="center", color="#333333")
    ax.set_title("Beyond 4 entries, the predictor adds hardware but no speed",
                 loc="left", fontsize=12, color="#333333")
    ax.set_xlabel("Processor size (thousand transistors, without memories)", color="#333333")
    ax.set_ylabel("Cycles, compared with basic (%)", color="#333333")
    ax.set_ylim(0, 110)
    ax.set_xlim(0, max(x) * 1.08)
    ax.spines[["top", "right"]].set_visible(False)
    ax.grid(axis="y", color="#e5e5e5", linewidth=0.8)
    ax.set_axisbelow(True)
    fig.tight_layout()
    fig.savefig("results/4_tradeoff.png", dpi=150)


if __name__ == "__main__":
    cycles = read_cycles()
    base = cycles["Basic"]
    rows = []
    print(f"{'version':12} {'transistors':>12} {'flip-flops':>11} {'gate depth':>11} {'cycles':>8}")
    for name, forwarding, predict, bits in VERSIONS:
        size, flops, depth = synthesize(name, forwarding, predict, bits)
        average = 100 * geometric_mean([cycles[name][p] / base[p] for p in base])
        rows.append((name, size, flops, depth, average))
        print(f"{name:12} {size:>12,} {flops:>11,} {depth:>11} {average:>7.1f}%", flush=True)
    draw(rows)
    print("\nCycles = average over five programs, basic = 100%")
    print("Graph saved as results/4_tradeoff.png")