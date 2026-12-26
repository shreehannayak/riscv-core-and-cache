module regfile_tb;
  reg         clk = 0;
  reg         we = 0;
  reg  [4:0]  rs1 = 0, rs2 = 0, rd = 0;
  reg  [31:0] wd = 0;
  wire [31:0] rd1, rd2;
  integer     errors = 0;

  regfile dut(.clk(clk), .we(we), .rs1(rs1), .rs2(rs2), .rd(rd),
              .wd(wd), .rd1(rd1), .rd2(rd2));

  always #5 clk = ~clk;      // the clock flips every 5 time units

  task write(input enable, input [4:0] t_rd, input [31:0] value);
    begin
      @(negedge clk); we = enable; rd = t_rd; wd = value;
      @(negedge clk); we = 0;
    end
  endtask

  task check(input [4:0] t_rs1, t_rs2, input [31:0] exp1, exp2);
    begin
      rs1 = t_rs1; rs2 = t_rs2; #1;
      if (rd1 !== exp1 || rd2 !== exp2) begin
        $display("FAIL x%0d=%0d (expected %0d), x%0d=%0d (expected %0d)",
                 rs1, rd1, exp1, rs2, rd2, exp2);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    write(1, 5, 42);
    write(1, 31, 100);
    check(5, 31, 42, 100);   // read two registers at once
    write(1, 0, 99);
    check(0, 5, 0, 42);      // x0 must stay 0
    write(0, 5, 7);
    check(5, 0, 42, 0);      // write is off, so x5 must not change
    write(1, 5, 8);
    check(5, 31, 8, 100);    // x5 changes, x31 does not

    if (errors == 0) $display("ALL REGFILE TESTS PASSED");
    else             $display("%0d TESTS FAILED", errors);
    $finish;
  end
endmodule