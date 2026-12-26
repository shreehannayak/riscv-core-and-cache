// runs one program and writes down every load (R) and store (W)
module tracer #(
  parameter FILE = "programs/test.hex",
  parameter OUT  = "traces/test.txt"
)(
  input clk, rst
);
  wire [31:0] pc;
  integer     f;

  cpu_single #(.FILE(FILE)) cpu(.clk(clk), .rst(rst), .pc(pc));

  initial f = $fopen(OUT, "w");

  always @(posedge clk)
    if (!rst) begin
      if (cpu.mem_read)  $fdisplay(f, "R %h", cpu.alu_y);
      if (cpu.mem_write) $fdisplay(f, "W %h", cpu.alu_y);
    end
endmodule

module trace_tb;
  reg clk = 0, rst = 1;
  always #5 clk = ~clk;

  tracer #(.FILE("programs/copy.hex"), .OUT("traces/copy.txt")) t1(.clk(clk), .rst(rst));
  tracer #(.FILE("programs/sort.hex"), .OUT("traces/sort.txt")) t2(.clk(clk), .rst(rst));
  tracer #(.FILE("programs/row.hex"),  .OUT("traces/row.txt"))  t3(.clk(clk), .rst(rst));
  tracer #(.FILE("programs/col.hex"),  .OUT("traces/col.txt"))  t4(.clk(clk), .rst(rst));

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (6000) @(negedge clk);
    $finish;
  end
endmodule