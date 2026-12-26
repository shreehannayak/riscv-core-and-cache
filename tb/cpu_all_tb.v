module cpu_all_tb;
  reg         clk = 0;
  reg         rst = 1;
  wire [31:0] pc;
  integer     errors = 0;

  cpu_single #(.FILE("programs/all.hex")) dut(.clk(clk), .rst(rst), .pc(pc));

  always #5 clk = ~clk;

  task check(input integer r, input [31:0] expected);
    if (dut.rf.regs[r] !== expected) begin
      $display("FAIL x%0d got=%h expected=%h", r, dut.rf.regs[r], expected);
      errors = errors + 1;
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (100) @(negedge clk);

    check(1, 32'hFFFFFFF8);   check(2, 32'h00000003);
    check(3, 32'hFFFFFFFB);   check(4, 32'hFFFFFFF5);
    check(5, 32'h00000018);   check(6, 32'h00000001);
    check(7, 32'h00000000);   check(8, 32'hFFFFFFFB);
    check(9, 32'h1FFFFFFF);   check(10, 32'hFFFFFFFF);
    check(11, 32'hFFFFFFFB);  check(12, 32'h00000000);
    check(13, 32'h00000001);  check(14, 32'h00000000);
    check(15, 32'hFFFFFFFC);  check(16, 32'h0000000F);
    check(17, 32'h00000008);  check(18, 32'h00000030);
    check(19, 32'h0000000F);  check(20, 32'hFFFFFFFC);
    check(21, 32'h12345000);  check(22, 32'h00001054);
    check(23, 32'hFFFF03F8);  check(24, 32'hFFFFFFF8);
    check(25, 32'h000000F8);  check(26, 32'hFFFFFFFF);
    check(27, 32'h0000FFFF);  check(28, 32'h000303F8);
    check(29, 32'h000000B4);  check(30, 32'h0000001A);
    check(31, 32'h000000C0);

    if (errors == 0) $display("ALL 37 INSTRUCTIONS PASSED");
    else             $display("%0d CHECKS FAILED", errors);
    $finish;
  end
endmodule