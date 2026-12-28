"""Turns three versions of the pipeline into gates and compares their size."""
import re
import subprocess

FILES = ["alu", "control", "immgen", "regfile", "hazard", "forward", "bpred", "cpu_pipe"]
SOURCES = "synth/mem_stub.v " + " ".join(f"rtl/{f}.v" for f in FILES)
VERSIONS = [("basic", 0, 0), ("forwarding", 1, 0), ("fwd+predict", 1, 1)]


def last_number(pattern, text):
    found = re.findall(pattern, text)
    return int(found[-1]) if found else None


def synthesize(name, forwarding, predict):
    script = "; ".join([
        f"read_verilog -sv {SOURCES}",
        f"chparam -set FORWARDING {forwarding} -set PREDICT {predict} cpu_pipe",
        "synth -top cpu_pipe -flatten",
        "dfflegalize -cell $_DFF_P_ 01",        # use one simple kind of flip-flop
        "opt_clean",
        "abc -g cmos4",                         # build everything from simple gates
        "opt_clean",
        "stat -tech cmos",
        "ltp -noff",                            # longest chain of gates
    ])
    log = f"synth/{name.replace('+', '_')}.log"
    result = subprocess.run(["yosys", "-q", "-l", log, "-p", "tee -a /dev/null log start; " + script],
                            capture_output=True, text=True)
    text = open(log).read()
    if result.returncode != 0:
        print(f"{name}: Yosys stopped with an error:")
        print((result.stdout + result.stderr)[-1500:])
        return None
    return (last_number(r"number of transistors:\s+(\d+)", text),
            last_number(r"\$_DFF_P_\s+(\d+)", text),
            last_number(r"length=(\d+)", text))


print(f"{'version':12} {'transistors':>12} {'flip-flops':>11} {'gate depth':>11}")
for name, forwarding, predict in VERSIONS:
    answer = synthesize(name, forwarding, predict)
    if answer:
        print(f"{name:12} {str(answer[0]):>12} {str(answer[1]):>11} {str(answer[2]):>11}")
        