# RISC-V Processor and Cache Simulator

A 32-bit RISC-V (RV32I) processor in Verilog, built first as a single-cycle design
and then as a five-stage pipeline, plus a Python cache simulator that replays the
processor's own memory accesses.

**Main results**
- Forwarding cut cycle counts by 23 to 30% on three benchmark programs.
- Reading a table by column instead of by row raised the miss rate from 25% to 100%.

## How it fits together

```mermaid
flowchart LR
    A[Test program] --> B[Single-cycle core]
    A --> C[Five-stage pipeline]
    B -- reference results --> C
    C --> D[Cycles, stalls, CPI]
    B -- memory trace --> E[Cache simulator]
    E --> F[Miss rate, AMAT]
```

## Processor

- 37 RV32I instructions: everything in the base set except `fence`, `ecall` and `ebreak`
- Pipeline stages: fetch, decode, execute, memory, write-back
- Hazard detection, forwarding and branch flushing (2-cycle penalty for a taken branch)
- Forwarding can be turned on or off with one parameter, to measure its effect

| Program | Cycles, no forwarding | Cycles, forwarding | CPI, forwarding | Saved |
| --- | --- | --- | --- | --- |
| Fibonacci | 207 | 146 | 1.40 | 29.5% |
| Array copy | 361 | 279 | 1.40 | 22.7% |
| Bubble sort | 479 | 358 | 1.44 | 25.3% |

The stalls that remain with forwarding are load-use stalls: 16 in the array copy and
28 in the bubble sort.

## Cache simulator

Supports different cache sizes, block sizes and numbers of ways, with LRU or FIFO.

![Miss rate by cache size](results/1_cache_size.png)

Both programs read the same 1024 numbers. Column order misses every time until the
cache is large enough to hold the whole 4 KB table.

![Miss rate by number of ways](results/2_ways.png)

In a 256 B direct-mapped cache, the source and destination arrays share the same
sets and evict each other. Two ways fix this.

![LRU against FIFO](results/3_policy.png)

LRU and FIFO gave the same result on most programs. LRU was slightly better on the
array copy.

## Testing

- Self-checking testbenches for the ALU, register file, immediate generator and data memory
- One program that runs all 37 instructions and checks 31 registers
- Pipeline registers and memory compared with the single-cycle core on each benchmark
- Cache simulator checked against four cases worked out by hand

## Run it

Needs Icarus Verilog, Python 3 and matplotlib. Run these from the main folder.

```
iverilog -g2012 -o sim rtl/*.v tb/cpu_all_tb.v && vvp sim
iverilog -g2012 -o sim rtl/*.v tb/bench_tb.v && vvp sim
iverilog -g2012 -o sim rtl/*.v tb/trace_tb.v && vvp sim
python3 cache_sim/experiments.py
```

## Limits

- Tested in simulation only, not on an FPGA, so clock speed was not measured
- Memory responds in one cycle; the cache is a separate simulator, not part of the core
- The benchmark programs are small
- AMAT uses assumed values: 1-cycle hit time and 50-cycle miss penalty

## Credits

Built as a learning project with substantial help from an AI assistant (Claude),
including much of the code. I ran, tested and debugged it myself.