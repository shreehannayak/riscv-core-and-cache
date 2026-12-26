module dmem(
  input             clk,
  input             we,        // 1 = store
  input      [2:0]  funct3,    // size: byte, half or word
  input      [31:0] addr,
  input      [31:0] wd,        // value to store
  output reg [31:0] rd         // value loaded
);
  reg [7:0] mem [0:4095];      // 4096 bytes = 4 KB

  integer i;
  initial for (i = 0; i < 4096; i = i + 1) mem[i] = 8'd0;

  wire [11:0] a  = addr[11:0];
  wire [7:0]  b0 = mem[a];
  wire [7:0]  b1 = mem[a + 12'd1];
  wire [7:0]  b2 = mem[a + 12'd2];
  wire [7:0]  b3 = mem[a + 12'd3];

  always @(*) begin
    case (funct3)
      3'b000:  rd = {{24{b0[7]}}, b0};         // lb:  byte, signed
      3'b001:  rd = {{16{b1[7]}}, b1, b0};     // lh:  half, signed
      3'b010:  rd = {b3, b2, b1, b0};          // lw:  word
      3'b100:  rd = {24'd0, b0};               // lbu: byte, unsigned
      3'b101:  rd = {16'd0, b1, b0};           // lhu: half, unsigned
      default: rd = 32'd0;
    endcase
  end

  always @(posedge clk) begin
    if (we) begin
      mem[a] <= wd[7:0];                       // sb, sh and sw
      if (funct3 == 3'b001 || funct3 == 3'b010)
        mem[a + 12'd1] <= wd[15:8];            // sh and sw
      if (funct3 == 3'b010) begin
        mem[a + 12'd2] <= wd[23:16];           // sw only
        mem[a + 12'd3] <= wd[31:24];
      end
    end
  end
endmodule