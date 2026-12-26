module control(
  input      [31:0] instr,
  output reg        reg_write,   // save a result to a register?
  output reg        mem_read,    // is this a load?
  output reg        mem_write,   // is this a store?
  output reg        alu_a_pc,    // ALU input a: 0 = register, 1 = PC
  output reg        alu_b_imm,   // ALU input b: 0 = register, 1 = immediate
  output reg        branch,      // beq, bne, blt...
  output reg        jump,        // jal or jalr
  output reg        jalr,        // jalr only
  output reg [1:0]  wb_sel,      // what to save: 0 ALU, 1 memory, 2 PC+4, 3 immediate
  output reg [3:0]  alu_op
);
  wire [6:0] opcode = instr[6:0];
  wire [2:0] funct3 = instr[14:12];
  wire       bit30  = instr[30];

  always @(*) begin
    // start with everything off
    reg_write = 0; mem_read = 0; mem_write = 0;
    alu_a_pc = 0; alu_b_imm = 0;
    branch = 0; jump = 0; jalr = 0;
    wb_sel = 2'd0; alu_op = 4'b0000;

    case (opcode)
      7'b0110011: begin                         // add, sub, and, or...
        reg_write = 1; alu_op = {bit30, funct3};
      end
      7'b0010011: begin                         // addi, andi, slli...
        reg_write = 1; alu_b_imm = 1;
        alu_op = (funct3 == 3'b101) ? {bit30, funct3} : {1'b0, funct3};
      end
      7'b0000011: begin                         // loads
        reg_write = 1; mem_read = 1; alu_b_imm = 1; wb_sel = 2'd1;
      end
      7'b0100011: begin                         // stores
        mem_write = 1; alu_b_imm = 1;
      end
      7'b1100011: begin                         // branches
        branch = 1;
        case (funct3[2:1])
          2'b10:   alu_op = 4'b0010;            // blt, bge:   signed compare
          2'b11:   alu_op = 4'b0011;            // bltu, bgeu: unsigned compare
          default: alu_op = 4'b1000;            // beq, bne:   subtract
        endcase
      end
      7'b1101111: begin                         // jal
        reg_write = 1; jump = 1; wb_sel = 2'd2;
      end
      7'b1100111: begin                         // jalr
        reg_write = 1; jump = 1; jalr = 1; alu_b_imm = 1; wb_sel = 2'd2;
      end
      7'b0110111: begin                         // lui
        reg_write = 1; wb_sel = 2'd3;
      end
      7'b0010111: begin                         // auipc
        reg_write = 1; alu_a_pc = 1; alu_b_imm = 1;
      end
      default: ;                                // unknown: do nothing
    endcase
  end
endmodule