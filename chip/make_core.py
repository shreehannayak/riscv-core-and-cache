"""Prepares the processor for chip layout: memories move outside, onto pins."""
import os
import shutil

os.makedirs("chip/build", exist_ok=True)
for name in ["alu", "control", "immgen", "hazard", "forward", "bpred"]:
    shutil.copy(f"rtl/{name}.v", f"chip/build/{name}.v")


def edit(source, target, changes):
    text = open(source).read()
    for old, new in changes:
        assert text.count(old) == 1, f"{source}: could not find: {old}"
        text = text.replace(old, new)
    open(target, "w").write(text)


# real registers have no starting value when a chip powers on
edit("rtl/regfile.v", "chip/build/regfile.v", [
    ("  integer i;\n  initial for (i = 0; i < 32; i = i + 1) regs[i] = 32'd0;\n", "")])

edit("rtl/cpu_pipe.v", "chip/build/cpu_core.v", [
    ("module cpu_pipe #(\n  parameter FILE = \"programs/test.hex\",\n", "module cpu_core #(\n"),
    ("  parameter PREDICT    = 0,\n  parameter BP_BITS    = 6\n",
     "  parameter PREDICT    = 1,\n  parameter BP_BITS    = 2\n"),
    ("  output reg [31:0] cycles, instret, stalls, flushes\n);\n",
     "  output     [31:0] imem_addr,\n  input      [31:0] imem_data,\n"
     "  output            dmem_we,\n  output     [2:0]  dmem_size,\n"
     "  output     [31:0] dmem_addr, dmem_wdata,\n  input      [31:0] dmem_rdata\n);\n"
     "  reg [31:0] cycles, instret, stalls, flushes;   // for simulation only\n"),
    ("  imem #(.FILE(FILE)) im(.addr(pc), .instr(if_instr));\n",
     "  assign imem_addr = pc;\n  assign if_instr  = imem_data;\n"),
    ("  dmem dm(.clk(clk), .we(mem_mem_write && !rst), .funct3(mem_instr[14:12]),\n"
     "          .addr(mem_y), .wd(mem_store), .rd(mem_load));\n",
     "  assign dmem_we    = mem_mem_write && !rst;\n  assign dmem_size  = mem_instr[14:12];\n"
     "  assign dmem_addr  = mem_y;\n  assign dmem_wdata = mem_store;\n"
     "  assign mem_load   = dmem_rdata;\n")])
print("CORE READY in chip/build")