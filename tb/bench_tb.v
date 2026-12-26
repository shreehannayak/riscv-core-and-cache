// runs one program on three processors and compares them
module bench #(
  parameter FILE = "programs/test.hex",
  parameter ID   = 0
)(
  input clk, rst
);
  wire [31:0] pc, c0, n0, s0, f0, c1, n1, s1, f1;
  wire        h0, h1;
  integer     i, errors = 0;

  cpu_single #(.FILE(FILE)) golden(.clk(clk), .rst(rst), .pc(pc));
  cpu_pipe #(.FILE(FILE), .FORWARDING(0)) off(.clk(clk), .rst(rst), .halted(h0),
    .cycles(c0), .instret(n0), .stalls(s0), .flushes(f0));
  cpu_pipe #(.FILE(FILE), .FORWARDING(1)) on(.clk(clk), .rst(rst), .halted(h1),
    .cycles(c1), .instret(n1), .stalls(s1), .flushes(f1));

  initial begin
    repeat (2000) @(negedge clk);
    #(ID);                               // print the results in order
    if (!(h0 === 1 && h1 === 1)) errors = errors + 1;
    for (i = 1; i < 32; i = i + 1)
      if (off.rf.regs[i] !== golden.rf.regs[i] ||
          on.rf.regs[i]  !== golden.rf.regs[i]) errors = errors + 1;
    for (i = 0; i < 4096; i = i + 1)
      if (off.dm.mem[i] !== golden.dm.mem[i] ||
          on.dm.mem[i]  !== golden.dm.mem[i]) errors = errors + 1;

    $display("%s  %s", FILE, (errors == 0) ? "PASS" : "FAIL");
    $display("  off: cycles=%0d instr=%0d stalls=%0d flushes=%0d CPI=%0.2f",
             c0, n0, s0, f0, (c0 * 1.0) / n0);
    $display("  on:  cycles=%0d instr=%0d stalls=%0d flushes=%0d CPI=%0.2f  saved=%0.1f%%",
             c1, n1, s1, f1, (c1 * 1.0) / n1, 100.0 - (100.0 * c1) / c0);
  end
endmodule

module bench_tb;
  reg clk = 0, rst = 1;
  always #5 clk = ~clk;

  bench #(.FILE("programs/fib.hex"),  .ID(1)) b1(.clk(clk), .rst(rst));
  bench #(.FILE("programs/copy.hex"), .ID(2)) b2(.clk(clk), .rst(rst));
  bench #(.FILE("programs/sort.hex"), .ID(3)) b3(.clk(clk), .rst(rst));

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (2005) @(negedge clk);
    if (b1.golden.rf.regs[1] === 32'd6765) $display("fib(20) = 6765, correct");
    else $display("fib(20) is WRONG");
    if ($signed(b3.golden.rf.regs[10]) === -40 && b3.golden.rf.regs[11] === 83)
         $display("sort: smallest = -40, largest = 83, correct");
    else $display("sort is WRONG");
    $finish;
  end
endmodule