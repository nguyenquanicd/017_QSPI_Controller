`timescale 1ns/1ps
// Simulation-only CDC jitter model of VLSIT_CELL_SYNC_2FF_RN (BUG-015 evidence).
// A real synchroniser that samples a changing input may resolve to the old or the new value,
// so a source change reaches Q after two or three destination edges, chosen independently per
// bit. This model holds the first stage on a change with probability one half, which makes the
// bits of a multi-bit bus arrive on different edges exactly as silicon can. Never synthesise it.
module VLSIT_CELL_SYNC_2FF_RN #(
  localparam logic [31:0] LPARA_CELL_STAGE = 2
) (
  input  wire  CK,
  input  wire  RN,
  input  wire  D,
  output logic Q
);
  logic [LPARA_CELL_STAGE-1:0] reg_chain;
  always @(posedge CK, negedge RN) begin
    if (!RN)
      reg_chain <= '0;
    else if ((D !== reg_chain[0]) && ($urandom % 2 == 0))
      reg_chain <= {reg_chain[LPARA_CELL_STAGE-2:0], reg_chain[0]};  // resolved to the old value
    else
      reg_chain <= {reg_chain[LPARA_CELL_STAGE-2:0], D};
  end
  assign Q = reg_chain[LPARA_CELL_STAGE-1];
endmodule
