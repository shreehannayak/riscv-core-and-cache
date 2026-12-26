module cpu_single_tb;
  reg         clk = 0;
  reg         rst = 1;
  wire [31:0] pc;

  cpu_single dut(.clk(clk), .rst(rst), .pc(pc));

  always #5 clk = ~clk;

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, cpu_single_tb);
    repeat (2) @(negedge clk);
    rst = 0;                          // let the processor start
    repeat (100) @(negedge clk);      // give it 100 clock ticks

    $display("x1 (sum) = %0d", dut.rf.regs[1]);
    $display("x2 (i)   = %0d", dut.rf.regs[2]);
    $display("memory   = %0d", dut.dm.mem[0]);
    if (dut.rf.regs[1] === 32'd55 && dut.dm.mem[0] === 8'd55)
      $display("CPU TEST PASSED");
    else
      $display("CPU TEST FAILED");
    $finish;
  end
endmodule