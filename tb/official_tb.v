// runs one official test on four versions of the processor at once
module official_tb;
  reg        clk = 0, rst = 1;
  reg [1023:0] text, data;
  integer    n = 0;

  wire [31:0] pc;
  wire        h1, h2, h3;
  wire [31:0] c1, i1, s1, f1, c2, i2, s2, f2, c3, i3, s3, f3;

  cpu_single p0(.clk(clk), .rst(rst), .pc(pc));
  cpu_pipe #(.FORWARDING(0), .PREDICT(0)) p1(.clk(clk), .rst(rst), .halted(h1),
    .cycles(c1), .instret(i1), .stalls(s1), .flushes(f1));
  cpu_pipe #(.FORWARDING(1), .PREDICT(0)) p2(.clk(clk), .rst(rst), .halted(h2),
    .cycles(c2), .instret(i2), .stalls(s2), .flushes(f2));
  cpu_pipe #(.FORWARDING(1), .PREDICT(1), .BP_BITS(2)) p3(.clk(clk), .rst(rst), .halted(h3),
    .cycles(c3), .instret(i3), .stalls(s3), .flushes(f3));

  always #5 clk = ~clk;

  initial begin
    if (!$value$plusargs("text=%s", text)) $finish;
    if (!$value$plusargs("data=%s", data)) $finish;
    #1;                                      // after the memories have set themselves up
    $readmemh(text, p0.im.mem);  $readmemh(data, p0.dm.mem);
    $readmemh(text, p1.im.mem);  $readmemh(data, p1.dm.mem);
    $readmemh(text, p2.im.mem);  $readmemh(data, p2.dm.mem);
    $readmemh(text, p3.im.mem);  $readmemh(data, p3.dm.mem);
    repeat (2) @(negedge clk);
    rst = 0;
    while (n < 20000 && !(h1 === 1 && h2 === 1 && h3 === 1)) begin
      @(negedge clk);
      n = n + 1;
    end
    // register a0 (x10) holds 1 when every case in the test passed
    $display("RESULT %0d %0d %0d %0d CYCLES %0d %0d %0d DONE %b%b%b",
             p0.rf.regs[10], p1.rf.regs[10], p2.rf.regs[10], p3.rf.regs[10],
             c1, c2, c3, h1, h2, h3);
    $finish;
  end
endmodule
