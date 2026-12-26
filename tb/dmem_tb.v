module dmem_tb;
  reg         clk = 0;
  reg         we = 0;
  reg  [2:0]  funct3 = 0;
  reg  [31:0] addr = 0, wd = 0;
  wire [31:0] rd;
  integer     errors = 0;

  dmem dut(.clk(clk), .we(we), .funct3(funct3), .addr(addr), .wd(wd), .rd(rd));

  always #5 clk = ~clk;

  task store(input enable, input [2:0] t_f3, input [31:0] t_addr, value);
    begin
      @(negedge clk); we = enable; funct3 = t_f3; addr = t_addr; wd = value;
      @(negedge clk); we = 0;
    end
  endtask

  task check(input [2:0] t_f3, input [31:0] t_addr, expected);
    begin
      funct3 = t_f3; addr = t_addr; #1;
      if (rd !== expected) begin
        $display("FAIL funct3=%b addr=%h got=%h expected=%h",
                 funct3, addr, rd, expected);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    store(1, 3'b010, 32'h100, 32'h8234F680);    // sw
    check(3'b010, 32'h100, 32'h8234F680);       // lw
    check(3'b000, 32'h100, 32'hFFFFFF80);       // lb,  negative byte
    check(3'b100, 32'h100, 32'h00000080);       // lbu, same byte, unsigned
    check(3'b001, 32'h100, 32'hFFFFF680);       // lh,  negative half
    check(3'b101, 32'h100, 32'h0000F680);       // lhu, same half, unsigned
    check(3'b000, 32'h102, 32'h00000034);       // lb,  third byte

    store(1, 3'b000, 32'h101, 32'h000000AA);    // sb changes one byte only
    check(3'b010, 32'h100, 32'h8234AA80);

    store(1, 3'b001, 32'h102, 32'h00001111);    // sh changes two bytes only
    check(3'b010, 32'h100, 32'h1111AA80);

    store(0, 3'b010, 32'h100, 32'h00000000);    // write is off
    check(3'b010, 32'h100, 32'h1111AA80);

    if (errors == 0) $display("ALL DMEM TESTS PASSED");
    else             $display("%0d TESTS FAILED", errors);
    $finish;
  end
endmodule