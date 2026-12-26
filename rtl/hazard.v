module hazard #(
  parameter FORWARDING = 1
)(
  input  [31:0] id_instr,        // instruction in Decode
  input  [4:0]  ex_rd,           // register the Execute instruction will write
  input         ex_reg_write,
  input         ex_mem_read,     // Execute instruction is a load
  input  [4:0]  mem_rd,          // register the Memory instruction will write
  input         mem_reg_write,
  output        stall
);
  wire [6:0] op  = id_instr[6:0];
  wire [4:0] rs1 = id_instr[19:15];
  wire [4:0] rs2 = id_instr[24:20];

  // which registers does this instruction really read?
  wire is_reg    = (op == 7'b0110011);
  wire is_imm    = (op == 7'b0010011);
  wire is_load   = (op == 7'b0000011);
  wire is_store  = (op == 7'b0100011);
  wire is_branch = (op == 7'b1100011);
  wire is_jalr   = (op == 7'b1100111);

  wire uses_rs1 = (is_reg || is_imm || is_load || is_store || is_branch || is_jalr)
                  && (rs1 != 5'd0);
  wire uses_rs2 = (is_reg || is_store || is_branch) && (rs2 != 5'd0);

  // is it waiting for an instruction ahead of it?
  wire needs_ex  = ex_reg_write  && ((uses_rs1 && rs1 == ex_rd)  ||
                                     (uses_rs2 && rs2 == ex_rd));
  wire needs_mem = mem_reg_write && ((uses_rs1 && rs1 == mem_rd) ||
                                     (uses_rs2 && rs2 == mem_rd));

  assign stall = FORWARDING ? (needs_ex && ex_mem_read)
                            : (needs_ex || needs_mem);
endmodule