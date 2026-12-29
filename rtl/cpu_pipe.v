module cpu_pipe #(
  parameter FILE = "programs/test.hex",
  parameter FORWARDING = 1,
  parameter PREDICT    = 0,
  parameter BP_BITS    = 6
)(
  input             clk,
  input             rst,
  output reg        halted,
  output reg [31:0] cycles, instret, stalls, flushes
);
  localparam NOP  = 32'h00000013;     // addi x0, x0, 0
  localparam HALT = 32'h0000006F;     // jal x0, 0 marks the end of a program

  // ---------- signals, grouped by stage ----------
  reg  [31:0] pc;
  wire [31:0] if_instr;

  reg         id_valid;
  reg  [31:0] id_pc, id_instr;
  wire [31:0] id_imm, id_rf1, id_rf2;
  wire        id_reg_write, id_mem_read, id_mem_write, id_a_pc, id_b_imm;
  wire        id_branch, id_jump, id_jalr;
  wire [1:0]  id_wb_sel;
  wire [3:0]  id_alu_op;

  reg         ex_valid, ex_reg_write, ex_mem_read, ex_mem_write, ex_a_pc, ex_b_imm;
  reg         ex_branch, ex_jump, ex_jalr;
  reg  [1:0]  ex_wb_sel;
  reg  [3:0]  ex_alu_op;
  reg  [31:0] ex_pc, ex_instr, ex_a, ex_b, ex_imm;
  wire [31:0] ex_y;
  wire        ex_zero;
  wire [1:0]  sel_a, sel_b;

  reg         mem_valid, mem_reg_write, mem_mem_write;
  reg  [1:0]  mem_wb_sel;
  reg  [31:0] mem_instr, mem_y, mem_store, mem_pc4, mem_imm;
  wire [31:0] mem_load;

  reg         wb_valid, wb_reg_write;
  reg  [31:0] wb_instr, wb_data;

  wire        stall;

  wire        if_taken;                 // the predictor's guess
  wire [31:0] if_target;
  reg         id_ptaken, ex_ptaken;     // the guess travels with the instruction
  reg  [31:0] id_ptarget, ex_ptarget;

  // ---------- 1. Fetch ----------
  imem #(.FILE(FILE)) im(.addr(pc), .instr(if_instr));

  // ---------- 2. Decode ----------
  control ctl(.instr(id_instr), .reg_write(id_reg_write), .mem_read(id_mem_read),
              .mem_write(id_mem_write), .alu_a_pc(id_a_pc), .alu_b_imm(id_b_imm),
              .branch(id_branch), .jump(id_jump), .jalr(id_jalr),
              .wb_sel(id_wb_sel), .alu_op(id_alu_op));
  immgen  ig(.instr(id_instr), .imm(id_imm));
  regfile rf(.clk(clk), .we(wb_reg_write && !rst),
             .rs1(id_instr[19:15]), .rs2(id_instr[24:20]), .rd(wb_instr[11:7]),
             .wd(wb_data), .rd1(id_rf1), .rd2(id_rf2));

  // if Write-back is saving this register right now, use the new value
  wire wb_writes = wb_reg_write && (wb_instr[11:7] != 5'd0);
  wire [31:0] id_a = (wb_writes && wb_instr[11:7] == id_instr[19:15]) ? wb_data : id_rf1;
  wire [31:0] id_b = (wb_writes && wb_instr[11:7] == id_instr[24:20]) ? wb_data : id_rf2;

  hazard #(.FORWARDING(FORWARDING)) hz(
    .id_instr(id_instr), .ex_rd(ex_instr[11:7]), .ex_reg_write(ex_reg_write),
    .ex_mem_read(ex_mem_read), .mem_rd(mem_instr[11:7]),
    .mem_reg_write(mem_reg_write), .stall(stall));

  // ---------- 3. Execute ----------
  forward #(.FORWARDING(FORWARDING)) fw(
    .ex_rs1(ex_instr[19:15]), .ex_rs2(ex_instr[24:20]),
    .mem_rd(mem_instr[11:7]), .mem_reg_write(mem_reg_write),
    .wb_rd(wb_instr[11:7]), .wb_reg_write(wb_reg_write),
    .sel_a(sel_a), .sel_b(sel_b));

  // what the Memory-stage instruction can pass back (anything except a load)
  wire [31:0] mem_result = (mem_wb_sel == 2'd2) ? mem_pc4 :
                           (mem_wb_sel == 2'd3) ? mem_imm : mem_y;

  wire [31:0] fwd_a = (sel_a == 2'd1) ? mem_result : (sel_a == 2'd2) ? wb_data : ex_a;
  wire [31:0] fwd_b = (sel_b == 2'd1) ? mem_result : (sel_b == 2'd2) ? wb_data : ex_b;
  wire [31:0] alu_a = ex_a_pc  ? ex_pc  : fwd_a;
  wire [31:0] alu_b = ex_b_imm ? ex_imm : fwd_b;
  alu alu0(.a(alu_a), .b(alu_b), .op(ex_alu_op), .y(ex_y), .zero(ex_zero));

  // branches compare directly, without waiting for the ALU
  wire        is_eq    = (fwd_a == fwd_b);
  wire        is_lt    = ($signed(fwd_a) < $signed(fwd_b));
  wire        is_ltu   = (fwd_a < fwd_b);
  wire        compare  = !ex_instr[14] ? is_eq : (ex_instr[13] ? is_ltu : is_lt);
  wire        taken    = ex_jump || (ex_branch && (compare ^ ex_instr[12]));
  wire [31:0] jump_sum = (ex_jalr ? fwd_a : ex_pc) + ex_imm;
  wire [31:0] jump_to  = {jump_sum[31:1], jump_sum[0] && !ex_jalr};

  // only flush when the guess was wrong
  wire        redirect = ex_valid && ((taken != ex_ptaken) ||
                                      (taken && (jump_to != ex_ptarget)));
  wire [31:0] target   = taken ? jump_to : ex_pc + 32'd4;

  bpred #(.PREDICT(PREDICT), .BITS(BP_BITS)) bp(
    .clk(clk), .rst(rst),
    .if_pc(pc), .if_taken(if_taken), .if_target(if_target),
    .upd(ex_valid && (ex_branch || ex_jump)), .upd_taken(taken),
    .upd_pc(ex_pc), .upd_target(jump_to));

  // ---------- 4. Memory ----------
  dmem dm(.clk(clk), .we(mem_mem_write && !rst), .funct3(mem_instr[14:12]),
          .addr(mem_y), .wd(mem_store), .rd(mem_load));

  // ---------- pipeline registers: everything moves one stage per tick ----------
  always @(posedge clk) begin
    // program counter
    if      (rst)      pc <= 32'd0;
    else if (redirect) pc <= target;
    else if (!stall)   pc <= if_taken ? if_target : pc + 32'd4;

    // Fetch -> Decode
    if (rst || redirect) begin
      id_valid <= 0; id_instr <= NOP; id_pc <= 0;
      id_ptaken <= 0; id_ptarget <= 0;
    end else if (!stall) begin
      id_valid <= 1; id_instr <= if_instr; id_pc <= pc;
      id_ptaken <= if_taken; id_ptarget <= if_target;
    end

    // Decode -> Execute (insert a bubble when flushing or stalling)
    if (rst || redirect || stall) begin
      ex_valid <= 0; ex_instr <= NOP; ex_pc <= 0;
      ex_ptaken <= 0; ex_ptarget <= 0;
      ex_a <= 0; ex_b <= 0; ex_imm <= 0;
      ex_reg_write <= 0; ex_mem_read <= 0; ex_mem_write <= 0;
      ex_a_pc <= 0; ex_b_imm <= 0;
      ex_branch <= 0; ex_jump <= 0; ex_jalr <= 0;
      ex_wb_sel <= 0; ex_alu_op <= 0;
    end else begin
      ex_valid <= id_valid; ex_instr <= id_instr; ex_pc <= id_pc;
      ex_ptaken <= id_ptaken; ex_ptarget <= id_ptarget;
      ex_a <= id_a; ex_b <= id_b; ex_imm <= id_imm;
      ex_reg_write <= id_reg_write; ex_mem_read <= id_mem_read;
      ex_mem_write <= id_mem_write;
      ex_a_pc <= id_a_pc; ex_b_imm <= id_b_imm;
      ex_branch <= id_branch; ex_jump <= id_jump; ex_jalr <= id_jalr;
      ex_wb_sel <= id_wb_sel; ex_alu_op <= id_alu_op;
    end

    // Execute -> Memory -> Write-back
    if (rst) begin
      mem_valid <= 0; mem_instr <= NOP; mem_reg_write <= 0; mem_mem_write <= 0;
      mem_wb_sel <= 0; mem_y <= 0; mem_store <= 0; mem_pc4 <= 0; mem_imm <= 0;
      wb_valid <= 0; wb_instr <= NOP; wb_reg_write <= 0; wb_data <= 0;
    end else begin
      mem_valid <= ex_valid; mem_instr <= ex_instr;
      mem_reg_write <= ex_reg_write; mem_mem_write <= ex_mem_write;
      mem_wb_sel <= ex_wb_sel; mem_y <= ex_y; mem_store <= fwd_b;
      mem_pc4 <= ex_pc + 32'd4; mem_imm <= ex_imm;

      wb_valid <= mem_valid; wb_instr <= mem_instr;
      wb_reg_write <= mem_reg_write;
      wb_data <= (mem_wb_sel == 2'd1) ? mem_load : mem_result;
    end
  end

  // ---------- counters for measuring performance ----------
  always @(posedge clk) begin
    if (rst) begin
      halted <= 0; cycles <= 0; instret <= 0; stalls <= 0; flushes <= 0;
    end else if (!halted) begin
      if (wb_valid && wb_instr == HALT) halted <= 1;
      else begin
        cycles <= cycles + 1;
        if (wb_valid)                      instret <= instret + 1;
        if (stall && !redirect)            stalls  <= stalls + 1;
        if (redirect && ex_instr != HALT)  flushes <= flushes + 1;
      end
    end
  end
endmodule