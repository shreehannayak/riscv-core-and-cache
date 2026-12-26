module alu_tb;
  reg  [31:0] a, b;
  reg  [3:0]  op;
  wire [31:0] y;
  wire        zero;
  integer     errors = 0;

  alu dut(.a(a), .b(b), .op(op), .y(y), .zero(zero));

  task check(input [3:0] t_op, input [31:0] t_a, t_b, expected);
    begin
      op = t_op; a = t_a; b = t_b; #10;
      if (y !== expected || zero !== (expected == 32'd0)) begin
        $display("FAIL op=%b a=%h b=%h got=%h expected=%h", op, a, b, y, expected);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    check(4'b0000, 5, 3, 8);                                // add
    check(4'b1000, 5, 3, 2);                                // subtract
    check(4'b1000, 5, 5, 0);                                // equal numbers give zero
    check(4'b1000, 3, 5, 32'hFFFFFFFE);                     // 3 - 5 = -2
    check(4'b0111, 12, 10, 8);                              // and
    check(4'b0110, 12, 10, 14);                             // or
    check(4'b0100, 12, 10, 6);                              // xor
    check(4'b0001, 1, 4, 16);                               // shift left
    check(4'b0101, 32'h80000000, 4, 32'h08000000);          // shift right
    check(4'b1101, 32'h80000000, 4, 32'hF8000000);          // shift right, keep sign
    check(4'b0010, 32'hFFFFFFFF, 1, 1);                     // signed: -1 < 1 is true
    check(4'b0011, 32'hFFFFFFFF, 1, 0);                     // unsigned: huge < 1 is false

    if (errors == 0) $display("ALL ALU TESTS PASSED");
    else             $display("%0d TESTS FAILED", errors);
    $finish;
  end
endmodule