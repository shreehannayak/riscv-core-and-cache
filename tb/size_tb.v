// one program on predictors with 2, 4, 8 and 64 entries
module sizes #(
  parameter FILE = "programs/fib.hex",
  parameter ID   = 0
)(
  input clk, rst
);
  wire [31:0] pc;
  wire [31:0] c1, c2, c3, c6, n1, n2, n3, n6, s1, s2, s3, s6, f1, f2, f3, f6;
  wire        h1, h2, h3, h6;
  integer     i, errors = 0;

  cpu_single #(.FILE(FILE)) golden(.clk(clk), .rst(rst), .pc(pc));
  cpu_pipe #(.FILE(FILE), .PREDICT(1), .BP_BITS(1)) p1(.clk(clk), .rst(rst),
    .halted(h1), .cycles(c1), .instret(n1), .stalls(s1), .flushes(f1));
  cpu_pipe #(.FILE(FILE), .PREDICT(1), .BP_BITS(2)) p2(.clk(clk), .rst(rst),
    .halted(h2), .cycles(c2), .instret(n2), .stalls(s2), .flushes(f2));
  cpu_pipe #(.FILE(FILE), .PREDICT(1), .BP_BITS(3)) p3(.clk(clk), .rst(rst),
    .halted(h3), .cycles(c3), .instret(n3), .stalls(s3), .flushes(f3));
  cpu_pipe #(.FILE(FILE), .PREDICT(1), .BP_BITS(6)) p6(.clk(clk), .rst(rst),
    .halted(h6), .cycles(c6), .instret(n6), .stalls(s6), .flushes(f6));

  initial begin
    repeat (7000) @(negedge clk);
    #(ID);
    if (!(h1 === 1 && h2 === 1 && h3 === 1 && h6 === 1)) errors = errors + 1;
    for (i = 1; i < 32; i = i + 1)
      if (p1.rf.regs[i] !== golden.rf.regs[i] || p2.rf.regs[i] !== golden.rf.regs[i] ||
          p3.rf.regs[i] !== golden.rf.regs[i] || p6.rf.regs[i] !== golden.rf.regs[i])
        errors = errors + 1;
    $display("%s %s  entries: 2=%0d  4=%0d  8=%0d  64=%0d",
             (errors == 0) ? "PASS" : "FAIL", FILE, c1, c2, c3, c6);
  end
endmodule

module size_tb;
  reg clk = 0, rst = 1;
  always #5 clk = ~clk;

  sizes #(.FILE("programs/fib.hex"),  .ID(1)) a(.clk(clk), .rst(rst));
  sizes #(.FILE("programs/copy.hex"), .ID(2)) b(.clk(clk), .rst(rst));
  sizes #(.FILE("programs/sort.hex"), .ID(3)) c(.clk(clk), .rst(rst));
  sizes #(.FILE("programs/row.hex"),  .ID(4)) d(.clk(clk), .rst(rst));
  sizes #(.FILE("programs/col.hex"),  .ID(1)) e(.clk(clk), .rst(rst));

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (7005) @(negedge clk);
    $finish;
  end
endmodule