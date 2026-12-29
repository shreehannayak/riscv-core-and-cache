"""Builds the official RISC-V tests and runs them on four versions of the processor."""
import glob
import os
import re
import shutil
import subprocess

TESTS = os.path.expanduser("~/riscv-tests/isa")
SKIP = {"fence_i": "changes its own program, but this processor has separate memories"}
CC = os.environ.get("RISCV_CC", "riscv64-unknown-elf-gcc -Wl,--no-relax -Wl,--build-id=none")
OBJCOPY = os.environ.get("RISCV_OBJCOPY", "riscv64-unknown-elf-objcopy")
OUT = "official/build"
NAMES = ["single-cycle", "basic pipeline", "forwarding", "prediction"]


def run(command):
    return subprocess.run(command, capture_output=True, text=True)


def section(elf, name):
    """Copy one part of the compiled test (its program or its data)."""
    path = f"{OUT}/part.bin"
    if os.path.exists(path):
        os.remove(path)
    run([OBJCOPY, "-O", "binary", "-j", name, elf, path])
    return open(path, "rb").read() if os.path.exists(path) else b""


def build(source, name):
    elf = f"{OUT}/{name}.elf"
    result = run(CC.split() + ["-march=rv32i", "-mabi=ilp32", "-static", "-nostdlib", "-nostartfiles",
                               "-I", "official", "-I", f"{TESTS}/macros/scalar",
                               "-T", "official/link.ld", source, "-o", elf])
    if result.returncode:
        return "did not compile: " + result.stderr.strip()[-200:]
    text, data = section(elf, ".text"), section(elf, ".data")
    if len(text) > 4096 or len(data) > 4096:
        return "too big for the 4 KB memories"
    text += (0x13).to_bytes(4, "little") * ((4096 - len(text)) // 4)      # fill with "do nothing"
    data = data.ljust(4096, b"\0")
    with open(f"{OUT}/{name}.text", "w") as f:
        f.writelines(f"{int.from_bytes(text[i:i + 4], 'little'):08x}\n" for i in range(0, 4096, 4))
    with open(f"{OUT}/{name}.data", "w") as f:
        f.writelines(f"{byte:02x}\n" for byte in data)
    return None


def main():
    sources = sorted(glob.glob(f"{TESTS}/rv32ui/*.S"))
    if not sources:
        raise SystemExit("Official tests not found in ~/riscv-tests")
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT)
    subprocess.run(["iverilog", "-g2012", "-o", f"{OUT}/sim", *sorted(glob.glob("rtl/*.v")),
                    "tb/official_tb.v"], check=True)
    passed, failed, totals = 0, [], [0, 0, 0]
    for source in sources:
        name = os.path.basename(source)[:-2]
        if name in SKIP:
            print(f"SKIP  {name}: {SKIP[name]}")
            continue
        problem = build(source, name)
        if not problem:
            output = run(["vvp", f"{OUT}/sim", f"+text={OUT}/{name}.text", f"+data={OUT}/{name}.data"]).stdout
            m = re.search(r"RESULT (\S+) (\S+) (\S+) (\S+) CYCLES (\S+) (\S+) (\S+) DONE (\S+)", output)
            if not m:
                problem = "no result: " + output.strip()[-200:]
            else:
                bad = [f"{NAMES[i]} (a0={m[i + 1]})" for i in range(4) if m[i + 1] != "1"]
                if m[8] != "111":
                    bad.append(f"did not stop ({m[8]})")
                problem = ", ".join(bad)
        if problem:
            failed.append(name)
            print(f"FAIL  {name}: {problem}")
        else:
            passed += 1
            totals = [a + int(b) for a, b in zip(totals, (m[5], m[6], m[7]))]
    print(f"\n{passed} official tests passed on all four versions, {len(failed)} failed, {len(SKIP)} skipped")
    print(f"Total cycles: basic={totals[0]}  forwarding={totals[1]}  prediction={totals[2]}")


if __name__ == "__main__":
    main()
