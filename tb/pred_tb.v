// compares three versions of the pipeline on one program
module compare #(
  parameter FILE = "programs/fib.hex",
  parameter ID   = 0
)(
  input clk, rst
);
  wire [31:0] pc;
  wire [31:0] c0, n0, s0, f0, c1, n1, s1, f1, c2, n2, s2, f2;
  wire        h0, h1, h2;
  integer     i, errors = 0;

  cpu_single #(.FILE(FILE)) golden(.clk(clk), .rst(rst), .pc(pc));
  cpu_pipe #(.FILE(FILE), .FORWARDING(0), .PREDICT(0)) basic(.clk(clk), .rst(rst),
    .halted(h0), .cycles(c0), .instret(n0), .stalls(s0), .flushes(f0));
  cpu_pipe #(.FILE(FILE), .FORWARDING(1), .PREDICT(0)) fwd(.clk(clk), .rst(rst),
    .halted(h1), .cycles(c1), .instret(n1), .stalls(s1), .flushes(f1));
  cpu_pipe #(.FILE(FILE), .FORWARDING(1), .PREDICT(1)) pred(.clk(clk), .rst(rst),
    .halted(h2), .cycles(c2), .instret(n2), .stalls(s2), .flushes(f2));

  initial begin
    repeat (13000) @(negedge clk);
    #(ID);
    if (!(h0 === 1 && h1 === 1 && h2 === 1)) errors = errors + 1;
    for (i = 1; i < 32; i = i + 1)
      if (basic.rf.regs[i] !== golden.rf.regs[i] ||
          fwd.rf.regs[i]   !== golden.rf.regs[i] ||
          pred.rf.regs[i]  !== golden.rf.regs[i]) errors = errors + 1;
    for (i = 0; i < 4096; i = i + 1)
      if (basic.dm.mem[i] !== golden.dm.mem[i] ||
          fwd.dm.mem[i]   !== golden.dm.mem[i] ||
          pred.dm.mem[i]  !== golden.dm.mem[i]) errors = errors + 1;

    $display("%s %s  basic=%0d  fwd=%0d  fwd+pred=%0d  flushes %0d->%0d  CPI %0.2f->%0.2f->%0.2f",
             (errors == 0) ? "PASS" : "FAIL", FILE, c0, c1, c2, f1, f2,
             (c0 * 1.0) / n0, (c1 * 1.0) / n1, (c2 * 1.0) / n2);
  end
endmodule

module pred_tb;
  reg clk = 0, rst = 1;
  always #5 clk = ~clk;

  compare #(.FILE("programs/fib.hex"),  .ID(1)) p1(.clk(clk), .rst(rst));
  compare #(.FILE("programs/copy.hex"), .ID(2)) p2(.clk(clk), .rst(rst));
  compare #(.FILE("programs/sort.hex"), .ID(3)) p3(.clk(clk), .rst(rst));
  compare #(.FILE("programs/row.hex"),  .ID(4)) p4(.clk(clk), .rst(rst));
  compare #(.FILE("programs/col.hex"),  .ID(1)) p5(.clk(clk), .rst(rst));

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (13005) @(negedge clk);
    $finish;
  end
endmodule