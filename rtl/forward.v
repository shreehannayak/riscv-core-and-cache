module forward #(
  parameter FORWARDING = 1
)(
  input  [4:0] ex_rs1, ex_rs2,    // registers the Execute instruction reads
  input  [4:0] mem_rd,
  input        mem_reg_write,
  input  [4:0] wb_rd,
  input        wb_reg_write,
  output [1:0] sel_a, sel_b       // 0 = register file, 1 = Memory, 2 = Write-back
);
  wire mem_ok = mem_reg_write && (mem_rd != 5'd0);
  wire wb_ok  = wb_reg_write  && (wb_rd  != 5'd0);

  // check Memory first, because it holds the newer value
  assign sel_a = (FORWARDING == 0)            ? 2'd0 :
                 (mem_ok && mem_rd == ex_rs1) ? 2'd1 :
                 (wb_ok  && wb_rd  == ex_rs1) ? 2'd2 : 2'd0;

  assign sel_b = (FORWARDING == 0)            ? 2'd0 :
                 (mem_ok && mem_rd == ex_rs2) ? 2'd1 :
                 (wb_ok  && wb_rd  == ex_rs2) ? 2'd2 : 2'd0;
endmodule