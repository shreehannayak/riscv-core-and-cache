# RISC-V Processor, from Verilog to Chip Layout

A 32-bit RISC-V (RV32I) processor in Verilog, with a five-stage pipeline, forwarding and
branch prediction. I measured each improvement, laid the design out as a chip in the open
SkyWater 130 nm process, and fed the processor's memory accesses into my own cache simulator.

**[Watch the pipeline run, tick by tick](https://shreehannayak.github.io/riscv-core-and-cache/)**

## Main result: fewer cycles is not the same as less time

| Version | Cycles | Time per cycle | Real time | Core area |
| --- | --- | --- | --- | --- |
| Basic pipeline | 100% | 17.8 ns | 100% | 0.23 mm² |
| + Forwarding | 73.5% | 23.3 ns | 96.4% | 0.25 mm² |
| + 4-entry branch predictor | 58.6% | 26.4 ns | **87.0%** | 0.29 mm² |

Forwarding and prediction together removed 41% of the cycles. They also made the slowest
path longer, so programs finish only about 13% sooner. Forwarding alone saved 26% of the
cycles but almost none of the time.

Cycles are the geometric mean of five small programs. Time per cycle is the slowest path
after layout, at the worst-case corner (100 °C, 1.60 V). Each version was laid out once,
with settings tuned on the final version, so small differences may be tool variation.

## Finding 2: a tiny predictor was enough

![Processor size against cycles](results/4_tradeoff.png)

| Predictor | Transistors (estimate) | Cycles |
| --- | --- | --- |
| None, forwarding only | 78,170 | 73.5% |
| 2 entries | 86,976 | 59.4% |
| **4 entries** | **93,098** | **58.6%** |
| 64 entries | 249,506 | 58.6% |

Four entries matched 64 on all five programs, in a processor 63% smaller. These programs
have few branches, so larger software would probably need more entries.

## Finding 3: access order can defeat a cache

![Miss rate by cache size](results/1_cache_size.png)

Two programs add up the same 32 × 32 table. Reading it by row misses 25% of the time.
Reading it by column misses every time, until the cache can hold the whole 4 KB table.

## How it fits together

```mermaid
flowchart LR
    A[Test programs] --> B[Single-cycle core]
    A --> C[Five-stage pipeline]
    B -- reference results --> C
    C --> D[Cycle counts]
    C --> E[Chip layout]
    D --> F[Real speed]
    E --> F
    B -- memory trace --> G[Cache simulator]
```

## The processor

- 37 RV32I instructions: the base set except `fence`, `ecall` and `ebreak`
- Five stages: fetch, decode, execute, memory, write-back
- Load-use stalls, forwarding from two stages, and a separate branch comparator
- Branch target buffer with 2-bit counters, 2 to 64 entries
- Forwarding, prediction and predictor size are parameters, so every version is the same code

| Program | Basic | Forwarding | + Prediction | Final cycles per instruction |
| --- | --- | --- | --- | --- |
| Fibonacci | 207 | 146 | 112 | 1.08 |
| Array copy | 361 | 279 | 227 | 1.14 |
| Bubble sort | 479 | 358 | 322 | 1.30 |
| Table by row | 11,269 | 8,197 | 6,155 | 1.20 |
| Table by column | 11,493 | 8,325 | 6,349 | 1.21 |

Bubble sort gains least from prediction, because its "swap or not" branch depends on the data.

## The chip layout

<img src="results/5_chip.png" alt="Layout of the processor core" width="360">

| | |
| --- | --- |
| Process | SkyWater 130 nm, using LibreLane |
| Clock | 35 MHz, meeting setup and hold at the worst-case corner |
| Area | 0.29 mm², without memories |
| Power | About 7 mW (tool estimate) |
| DRC, LVS and antenna errors | 0 |

The first layout missed timing by 5 ns at 25 ns per cycle. Slowing the clock made the tool
build a slower chip. Reading the critical path showed slow OR gates and delay cells. Speed-focused
synthesis and banning those delay cells barely helped or did harm separately. Together they cut the slowest path
from about 30 ns to 26.4 ns. Every attempt is in [chip_versions.txt](results/chip_versions.txt).

## Testing

- Self-checking testbenches for the ALU, register file, immediate generator and data memory
- One program that runs all 37 instructions
- Final registers and memory compared with the single-cycle core, on every benchmark and version
- The version used for layout re-tested with its memories outside the core
- Cache simulator checked against four cases worked out by hand

## Run it

Needs Icarus Verilog, Yosys, Python 3 and matplotlib. Run from the main folder.

```
iverilog -g2012 -o sim rtl/*.v tb/cpu_all_tb.v && vvp sim    # all instructions
iverilog -g2012 -o sim rtl/*.v tb/pred_tb.v && vvp sim       # three pipeline versions
iverilog -g2012 -o sim rtl/*.v tb/trace_tb.v && vvp sim      # memory traces
python3 cache_sim/experiments.py                             # cache graphs
python3 synth/tradeoff.py                                    # size against cycles
```

The chip layout also needs LibreLane 3 and Docker.

```
python3 chip/make_core.py
librelane --dockerized --run-tag signoff chip/config.json
python3 chip/summary.py signoff
```

## Limits

- Simulated and laid out, but not manufactured or run on an FPGA
- Slow-edge and wire-load warnings remain, and would need fixing before manufacture
- Memories respond within one cycle and are not part of the layout
- The cache is a separate simulator, not hardware inside the processor
- The programs are small, and the official RISC-V tests have not been run yet

## Next steps

- Shorten the slowest path, so that the saved cycles turn into saved time
- Run the official RISC-V tests and larger programs
- Put the cache inside the processor
- Run it on an FPGA

## Credits

By Shreehan Nayak. Built as a learning project with substantial help from an AI assistant,
including much of the code. I ran, tested and debugged it myself.
