module immgen_tb;
  reg  [31:0] instr;
  wire [31:0] imm;
  integer     errors = 0;

  immgen dut(.instr(instr), .imm(imm));

  task check(input [31:0] t_instr, expected);
    begin
      instr = t_instr; #1;
      if (imm !== expected) begin
        $display("FAIL instr=%h got=%0d expected=%0d",
                 instr, $signed(imm), $signed(expected));
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    check(32'h00500093, 5);               // addi x1, x0, 5
    check(32'hFFF00093, -1);              // addi x1, x0, -1
    check(32'h0080A103, 8);               // lw   x2, 8(x1)
    check(32'h0020A623, 12);              // sw   x2, 12(x1)
    check(32'hFE20AE23, -4);              // sw   x2, -4(x1)
    check(32'h00208463, 8);               // beq  x1, x2, +8
    check(32'hFE208EE3, -4);              // beq  x1, x2, -4
    check(32'h123450B7, 32'h12345000);    // lui  x1, 0x12345
    check(32'h010000EF, 16);              // jal  x1, +16
    check(32'hFF9FF06F, -8);              // jal  x0, -8

    if (errors == 0) $display("ALL IMMGEN TESTS PASSED");
    else             $display("%0d TESTS FAILED", errors);
    $finish;
  end
endmodule