module imem #(
  parameter FILE = "programs/test.hex"
)(
  input  [31:0] addr,
  output [31:0] instr
);
  reg [31:0] mem [0:1023];               // space for 1024 instructions

  integer i;
  initial begin
    for (i = 0; i < 1024; i = i + 1)
      mem[i] = 32'h00000013;             // fill with "do nothing"
    $readmemh(FILE, mem);                // then load the program
  end

  assign instr = mem[addr[11:2]];
endmodule