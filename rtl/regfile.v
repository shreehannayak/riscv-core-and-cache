module regfile(
  input         clk,
  input         we,          // write enable: 1 = save, 0 = don't
  input  [4:0]  rs1, rs2,    // which two registers to read
  input  [4:0]  rd,          // which register to write
  input  [31:0] wd,          // the value to write
  output [31:0] rd1, rd2     // the two values read
);
  reg [31:0] regs [0:31];    // 32 registers, 32 bits each

  integer i;
  initial for (i = 0; i < 32; i = i + 1) regs[i] = 32'd0;

  always @(posedge clk)
    if (we && rd != 5'd0) regs[rd] <= wd;

  assign rd1 = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
  assign rd2 = (rs2 == 5'd0) ? 32'd0 : regs[rs2];
endmodule