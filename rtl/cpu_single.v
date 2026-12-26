module cpu_single #(
  parameter FILE = "programs/test.hex"
)(
  input             clk,
  input             rst,
  output reg [31:0] pc
);
  wire [31:0] instr, imm, rd1, rd2, alu_y, mem_rd;
  wire        reg_write, mem_read, mem_write, alu_a_pc, alu_b_imm;
  wire        branch, jump, jalr, zero;
  wire [1:0]  wb_sel;
  wire [3:0]  alu_op;
  reg  [31:0] wb_data;

  // 1. Fetch the instruction
  imem #(.FILE(FILE)) im(.addr(pc), .instr(instr));

  // 2. Decode it and read the registers
  control ctl(.instr(instr), .reg_write(reg_write), .mem_read(mem_read),
              .mem_write(mem_write), .alu_a_pc(alu_a_pc), .alu_b_imm(alu_b_imm),
              .branch(branch), .jump(jump), .jalr(jalr),
              .wb_sel(wb_sel), .alu_op(alu_op));
  immgen  ig(.instr(instr), .imm(imm));
  regfile rf(.clk(clk), .we(reg_write && !rst),
             .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]),
             .wd(wb_data), .rd1(rd1), .rd2(rd2));

  // 3. Do the maths
  wire [31:0] alu_a = alu_a_pc  ? pc  : rd1;
  wire [31:0] alu_b = alu_b_imm ? imm : rd2;
  alu alu0(.a(alu_a), .b(alu_b), .op(alu_op), .y(alu_y), .zero(zero));

  // 4. Load or store
  dmem dm(.clk(clk), .we(mem_write && !rst), .funct3(instr[14:12]),
          .addr(alu_y), .wd(rd2), .rd(mem_rd));

  // 5. Choose what to save in the register
  wire [31:0] pc_plus4 = pc + 32'd4;
  always @(*) begin
    case (wb_sel)
      2'd0: wb_data = alu_y;
      2'd1: wb_data = mem_rd;
      2'd2: wb_data = pc_plus4;
      2'd3: wb_data = imm;
    endcase
  end

  // 6. Choose the next instruction
  wire        taken   = branch && (zero ^ instr[12] ^ instr[14]);
  wire [31:0] next_pc = jalr            ? {alu_y[31:1], 1'b0} :
                        (jump || taken) ? pc + imm :
                                          pc_plus4;

  always @(posedge clk)
    if (rst) pc <= 32'd0;
    else     pc <= next_pc;
endmodule