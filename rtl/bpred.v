// remembers past branches and guesses what they will do next time
module bpred #(
  parameter PREDICT = 1,
  parameter BITS    = 6                      // 2^6 = 64 entries
)(
  input         clk, rst,

  // Fetch asks: will this instruction jump, and where to?
  input  [31:0] if_pc,
  output        if_taken,
  output [31:0] if_target,

  // Execute reports what really happened
  input         upd,
  input         upd_taken,
  input  [31:0] upd_pc,
  input  [31:0] upd_target
);
  localparam N = 1 << BITS;

  reg        valid   [0:N-1];
  reg [31:0] pcs     [0:N-1];                // which branch this entry is for
  reg [31:0] targets [0:N-1];                // where it jumped last time
  reg [1:0]  counter [0:N-1];                // 0,1 = guess stay    2,3 = guess jump

  wire [BITS-1:0] r = if_pc[BITS+1:2];
  wire [BITS-1:0] w = upd_pc[BITS+1:2];

  assign if_taken  = (PREDICT != 0) && valid[r] && (pcs[r] == if_pc) && (counter[r] >= 2'd2);
  assign if_target = targets[r];

  wire known = valid[w] && (pcs[w] == upd_pc);

  integer i;
  always @(posedge clk) begin
    if (rst) begin
      for (i = 0; i < N; i = i + 1) valid[i] <= 1'b0;
    end else if (upd) begin
      if (known) begin
        if (upd_taken) begin
          targets[w] <= upd_target;
          if (counter[w] != 2'd3) counter[w] <= counter[w] + 2'd1;
        end else begin
          if (counter[w] != 2'd0) counter[w] <= counter[w] - 2'd1;
        end
      end else if (upd_taken) begin          // first time we see it jump
        valid[w]   <= 1'b1;
        pcs[w]     <= upd_pc;
        targets[w] <= upd_target;
        counter[w] <= 2'd2;
      end
    end
  end
endmodule