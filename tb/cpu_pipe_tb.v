module cpu_pipe_tb;
  reg     clk = 0;
  reg     rst = 1;
  integer i, errors = 0;

  wire        h0, h1, h2, h3;
  wire [31:0] c0, n0, s0, f0,  c1, n1, s1, f1;
  wire [31:0] c2, n2, s2, f2,  c3, n3, s3, f3;
  wire [31:0] pc_a, pc_b;

  // the trusted single-cycle processor
  cpu_single #(.FILE("programs/test.hex")) ref_sum(.clk(clk), .rst(rst), .pc(pc_a));
  cpu_single #(.FILE("programs/all.hex"))  ref_all(.clk(clk), .rst(rst), .pc(pc_b));

  // the pipeline, forwarding off and on
  cpu_pipe #(.FILE("programs/test.hex"), .FORWARDING(0)) sum_off(.clk(clk), .rst(rst),
    .halted(h0), .cycles(c0), .instret(n0), .stalls(s0), .flushes(f0));
  cpu_pipe #(.FILE("programs/test.hex"), .FORWARDING(1)) sum_on (.clk(clk), .rst(rst),
    .halted(h1), .cycles(c1), .instret(n1), .stalls(s1), .flushes(f1));
  cpu_pipe #(.FILE("programs/all.hex"),  .FORWARDING(0)) all_off(.clk(clk), .rst(rst),
    .halted(h2), .cycles(c2), .instret(n2), .stalls(s2), .flushes(f2));
  cpu_pipe #(.FILE("programs/all.hex"),  .FORWARDING(1)) all_on (.clk(clk), .rst(rst),
    .halted(h3), .cycles(c3), .instret(n3), .stalls(s3), .flushes(f3));

  always #5 clk = ~clk;

  task report(input [8*14-1:0] name, input [31:0] c, n, s, f);
    $display("%s  cycles=%0d instructions=%0d stalls=%0d flushes=%0d CPI=%0.2f",
             name, c, n, s, f, (c * 1.0) / n);
  endtask

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (300) @(negedge clk);

    if (!(h0 && h1 && h2 && h3)) begin
      $display("FAIL a program did not finish: %b %b %b %b", h0, h1, h2, h3);
      errors = errors + 1;
    end

    for (i = 1; i < 32; i = i + 1) begin
      if (sum_off.rf.regs[i] !== ref_sum.rf.regs[i] ||
          sum_on.rf.regs[i]  !== ref_sum.rf.regs[i]) begin
        $display("FAIL sum x%0d off=%h on=%h expected=%h", i,
                 sum_off.rf.regs[i], sum_on.rf.regs[i], ref_sum.rf.regs[i]);
        errors = errors + 1;
      end
      if (all_off.rf.regs[i] !== ref_all.rf.regs[i] ||
          all_on.rf.regs[i]  !== ref_all.rf.regs[i]) begin
        $display("FAIL all x%0d off=%h on=%h expected=%h", i,
                 all_off.rf.regs[i], all_on.rf.regs[i], ref_all.rf.regs[i]);
        errors = errors + 1;
      end
    end

    report("sum, fwd off", c0, n0, s0, f0);
    report("sum, fwd on ", c1, n1, s1, f1);
    report("all, fwd off", c2, n2, s2, f2);
    report("all, fwd on ", c3, n3, s3, f3);

    if (errors == 0) $display("PIPELINE MATCHES SINGLE-CYCLE");
    else             $display("%0d CHECKS FAILED", errors);
    $finish;
  end
endmodule