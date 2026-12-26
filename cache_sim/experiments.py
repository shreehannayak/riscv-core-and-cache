"""Runs the cache experiments, prints the tables and draws three graphs."""
import os
import matplotlib
matplotlib.use("Agg")                               # save pictures, no window needed
import matplotlib.pyplot as plt
from cache import read_trace, simulate

HIT_TIME = 1                                        # cycles (assumed)
MISS_PENALTY = 50                                   # cycles (assumed)
BLUE, ORANGE, INK = "#257de0", "#f47230", "#333333"

traces = {n: read_trace(f"traces/{n}.txt") for n in ["row", "col", "copy", "sort"]}
# made-up pattern: one busy address (0) mixed with a stream of new addresses
traces["busy*"] = [a for i in range(1000) for a in (0, 1024 + 16 * i)]
os.makedirs("results", exist_ok=True)


def miss(name, size, ways=1, policy="LRU"):
    return 100 * simulate(traces[name], size, 16, ways, policy).miss_rate()


def new_chart(title, ylabel):
    fig, ax = plt.subplots(figsize=(7, 4))
    ax.set_title(title, loc="left", fontsize=12, color=INK)
    ax.set_ylabel(ylabel, color=INK)
    ax.spines[["top", "right"]].set_visible(False)
    ax.grid(axis="y", color="#e5e5e5", linewidth=0.8)
    ax.set_axisbelow(True)
    ax.set_ylim(0, 112)
    return fig, ax


def save(fig, name):
    fig.tight_layout()
    fig.savefig(f"results/{name}.png", dpi=150)
    plt.close(fig)


# ---- 1. Cache size: row order against column order ----
sizes = [256, 512, 1024, 2048, 4096]
labels = ["256 B", "512 B", "1 KB", "2 KB", "4 KB"]
print("Miss rate (%) by cache size, direct-mapped")
for name in ["row", "col", "copy", "sort"]:
    print(f"  {name:5}", [round(miss(name, s), 1) for s in sizes])

fig, ax = new_chart("Column order misses every time until the whole table fits",
                    "Miss rate (%)")
for name, color, text in [("col", ORANGE, "Column order"), ("row", BLUE, "Row order")]:
    values = [miss(name, s) for s in sizes]
    ax.plot(labels, values, color=color, linewidth=2, marker="o", markersize=8, label=text)
    ax.annotate(text, (1, values[1]), xytext=(0, 9), textcoords="offset points",
                ha="center", color=INK)
ax.set_xlabel("Cache size (direct-mapped, 16-byte blocks)", color=INK)
ax.legend(frameon=False, loc="center left")
save(fig, "1_cache_size")

# ---- 2. Number of ways: the array copy ----
ways = [1, 2, 4, 8]
values = [miss("copy", 256, w) for w in ways]
print("\nArray copy, 256 B cache, miss rate (%) by ways")
print("  ", dict(zip(ways, [round(v, 1) for v in values])))

fig, ax = new_chart("Two ways remove the array copy's conflict misses", "Miss rate (%)")
bars = ax.bar([str(w) for w in ways], values, width=0.5, color=BLUE)
ax.bar_label(bars, fmt="%.1f%%", padding=3, color=INK)
ax.set_xlabel("Number of ways (256 B cache, 16-byte blocks, LRU)", color=INK)
save(fig, "2_ways")

# ---- 3. Replacement policy: LRU against FIFO ----
names = ["row", "col", "copy", "sort", "busy*"]
print("\nMiss rate (%) for a 64 B, 2-way cache")
fig, ax = new_chart("LRU matches or beats FIFO in these tests", "Miss rate (%)")
for shift, policy, color in [(-0.2, "LRU", BLUE), (0.2, "FIFO", ORANGE)]:
    values = [miss(n, 64, 2, policy) for n in names]
    print(f"  {policy:5}", dict(zip(names, [round(v, 1) for v in values])))
    bars = ax.bar([i + shift for i in range(5)], values, width=0.37, color=color, label=policy)
    ax.bar_label(bars, fmt="%.0f", padding=3, color=INK)
ax.set_xticks(range(5), names)
ax.set_xlabel("Program (64 B, 2-way cache)     * = made-up pattern, not a program", color=INK)
ax.legend(frameon=False, loc="upper right")
save(fig, "3_policy")

# ---- Average memory access time ----
print(f"\nAMAT in cycles, 1 KB direct-mapped (hit={HIT_TIME}, miss penalty={MISS_PENALTY})")
for name in ["row", "col", "copy", "sort"]:
    amat = HIT_TIME + miss(name, 1024) / 100 * MISS_PENALTY
    print(f"  {name:5} {amat:.1f}")
print("\nGraphs saved in results/")