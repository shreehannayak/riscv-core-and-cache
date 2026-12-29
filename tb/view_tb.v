// records what every pipeline stage is doing, for the web page
module viewer #(
  parameter FILE = "programs/fib.hex",
  parameter OUT  = "traces/view_fib_best.txt",
  parameter FORWARDING = 1,
  parameter PREDICT    = 1
)(
  input clk, rst
);
  wire        halted;
  wire [31:0] cycles, instret, stalls, flushes;
  integer     f;

  cpu_pipe #(.FILE(FILE), .FORWARDING(FORWARDING), .PREDICT(PREDICT), .BP_BITS(2))
    cpu(.clk(clk), .rst(rst), .halted(halted), .cycles(cycles),
        .instret(instret), .stalls(stalls), .flushes(flushes));

  reg [31:0] wb_pc = 0;                       // the design itself does not keep this
  always @(posedge clk) wb_pc <= cpu.mem_pc4 - 32'd4;

  wire at_end = halted || (cpu.wb_valid && cpu.wb_instr == 32'h0000006F);

  initial f = $fopen(OUT, "w");

  always @(negedge clk)
    if (!rst && cycles !== 32'bx && !at_end)
      $fdisplay(f, "%0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
        cycles, cpu.pc,
        cpu.id_valid,  cpu.id_pc,
        cpu.ex_valid,  cpu.ex_pc,
        cpu.mem_valid, cpu.mem_pc4 - 32'd4,
        cpu.wb_valid,  wb_pc,
        cpu.stall, cpu.redirect, cpu.if_taken,
        cpu.sel_a, cpu.sel_b, cpu.taken,
        cpu.wb_reg_write, cpu.wb_instr[11:7], cpu.wb_data,
        (cpu.mem_wb_sel == 2'd1), cpu.mem_mem_write, cpu.mem_y,
        cpu.mem_mem_write ? cpu.mem_store : cpu.mem_load);
endmodule

module view_tb;
  reg clk = 0, rst = 1;
  always #5 clk = ~clk;

  viewer #("programs/fib.hex",  "traces/view_fib_basic.txt",  0, 0) a1(clk, rst);
  viewer #("programs/fib.hex",  "traces/view_fib_fwd.txt",    1, 0) a2(clk, rst);
  viewer #("programs/fib.hex",  "traces/view_fib_best.txt",   1, 1) a3(clk, rst);
  viewer #("programs/copy.hex", "traces/view_copy_basic.txt", 0, 0) b1(clk, rst);
  viewer #("programs/copy.hex", "traces/view_copy_fwd.txt",   1, 0) b2(clk, rst);
  viewer #("programs/copy.hex", "traces/view_copy_best.txt",  1, 1) b3(clk, rst);
  viewer #("programs/sort.hex", "traces/view_sort_basic.txt", 0, 0) c1(clk, rst);
  viewer #("programs/sort.hex", "traces/view_sort_fwd.txt",   1, 0) c2(clk, rst);
  viewer #("programs/sort.hex", "traces/view_sort_best.txt",  1, 1) c3(clk, rst);

  initial begin
    repeat (2) @(posedge clk);
    #1 rst = 0;                               // so tick 1 is recorded too
    repeat (700) @(negedge clk);
    $finish;
  end
endmodule
