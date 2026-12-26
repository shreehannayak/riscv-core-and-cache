module alu(
  input  [31:0] a, b,
  input  [3:0]  op,
  output reg [31:0] y,
  output zero
);
  always @(*) begin
    case (op)
      4'b0000: y = a + b;                                       // add
      4'b1000: y = a - b;                                       // subtract
      4'b0111: y = a & b;                                       // and
      4'b0110: y = a | b;                                       // or
      4'b0100: y = a ^ b;                                       // xor
      4'b0001: y = a << b[4:0];                                 // shift left
      4'b0101: y = a >> b[4:0];                                 // shift right
      4'b1101: y = $signed(a) >>> b[4:0];                       // shift right, keep sign
      4'b0010: y = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;   // less than, signed
      4'b0011: y = (a < b) ? 32'd1 : 32'd0;                     // less than, unsigned
      default: y = 32'd0;
    endcase
  end

  assign zero = (y == 32'd0);
endmodule
