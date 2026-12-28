module core_tb;
  reg         clk = 0, rst = 1;
  wire        halted, we;
  wire [2:0]  size;
  wire [31:0] iaddr, idata, daddr, wdata, rdata;

  cpu_core dut(.clk(clk), .rst(rst), .halted(halted),
    .imem_addr(iaddr), .imem_data(idata), .dmem_we(we), .dmem_size(size),
    .dmem_addr(daddr), .dmem_wdata(wdata), .dmem_rdata(rdata));

  // the memories now sit outside the processor
  imem #(.FILE("programs/sort.hex")) im(.addr(iaddr), .instr(idata));
  dmem dm(.clk(clk), .we(we), .funct3(size), .addr(daddr), .wd(wdata), .rd(rdata));

  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    repeat (600) @(negedge clk);
    $display("smallest=%0d largest=%0d cycles=%0d",
             $signed(dut.rf.regs[10]), $signed(dut.rf.regs[11]), dut.cycles);
    if (halted === 1 && $signed(dut.rf.regs[10]) === -40 &&
        dut.rf.regs[11] === 83 && dut.cycles === 322)
         $display("CHIP CORE PASSED");
    else $display("CHIP CORE FAILED");
    $finish;
  end
endmodule