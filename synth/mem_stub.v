// empty stand-ins, so memories are not counted as processor area
(* blackbox *)
module imem #(parameter FILE = "")(input [31:0] addr, output [31:0] instr);
endmodule

(* blackbox *)
module dmem(input clk, input we, input [2:0] funct3,
            input [31:0] addr, input [31:0] wd, output [31:0] rd);
endmodule
