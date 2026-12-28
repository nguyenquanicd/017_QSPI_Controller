`timescale 1ns/1ps
// Generic serial peripheral for any SPI mode, bit order, lane format and word length. The testbench
// sets the cfg_* variables before a command; the BFM records what it received and returns tx[].
// Bits move in groups of L lanes. MSB first: the highest remaining bits, highest bit on the highest
// lane. LSB first: the lowest remaining bits, lowest bit on IO0. One lane: in on IO0, out on IO1.
module qspi_dev_bfm #(parameter real T_V = 1.0) (
  input  wire       sck,
  input  wire       cs_n,
  input  wire [3:0] io_i,
  output reg  [3:0] io_o,
  output reg  [3:0] io_oe
);
  reg cfg_cpol = 0, cfg_cpha = 0, cfg_lsb = 0, cfg_rd = 0;
  integer cfg_lop = 1, cfg_lad = 1, cfg_lda = 1, cfg_abits = 0, cfg_mbits = 0, cfg_dummy = 0, cfg_wl = 8;
  reg [31:0] tx [0:4095]; reg [31:0] rx [0:4095];
  reg [7:0] got_op; reg [31:0] got_addr, got_mode;
  integer n_units = 0, n_edges = 0, left_bits = 0, n_frames = 0;
  integer ph, cnt, ou, ob; reg [31:0] acc; reg rd_on;
  wire s_edge = sck ^ (cfg_cpol != cfg_cpha);   // rises on the sample edge
  real t_v = T_V;                               // output delay, a test may change it while CS is high
  initial begin io_o = 0; io_oe = 0; rd_on = 0; ph = 9; end

  task take(input integer l, input integer n);   // one group of an n-bit field
    integer b;
    begin
      for (b = 0; b < l; b = b + 1)
        if (cfg_lsb) acc[cnt + b] = io_i[b];
        else         acc[n - 1 - cnt - b] = io_i[l - 1 - b];
      cnt = cnt + l;
    end
  endtask
  task go(input integer after);                   // choose the phase that follows phase "after"
    begin
      cnt = 0; acc = 0;
      if (after < 1 && cfg_abits != 0) ph = 1;
      else if (after < 2 && cfg_mbits != 0) ph = 2;
      else if (after < 3 && cfg_dummy != 0) ph = 3;
      else begin ph = 4; rd_on = cfg_rd; ou = 0; ob = 0; end
    end
  endtask

  always @(negedge cs_n) begin
    ph = 0; cnt = 0; acc = 0; n_units = 0; n_edges = 0; left_bits = 0; rd_on = 0; n_frames = n_frames + 1;
    got_op = 8'hxx; got_addr = 32'hx; got_mode = 32'hx;
  end
  always @(posedge s_edge) if (!cs_n) begin
    n_edges = n_edges + 1;
    case (ph)
      0: begin take(cfg_lop, 8); if (cnt == 8) begin got_op = acc[7:0]; go(0); end end
      1: begin take(cfg_lad, cfg_abits); if (cnt == cfg_abits) begin got_addr = acc; go(1); end end
      2: begin take(cfg_lad, cfg_mbits); if (cnt == cfg_mbits) begin got_mode = acc; go(2); end end
      3: begin cnt = cnt + 1; if (cnt == cfg_dummy) go(3); end
      4: begin
           take(cfg_lda, cfg_wl);
           if (cnt == cfg_wl) begin rx[n_units] = acc; n_units = n_units + 1; cnt = 0; acc = 0; end
           left_bits = cnt;
         end
      default: ;
    endcase
  end
  integer b2; reg [3:0] ov;
  always @(negedge s_edge) if (!cs_n && rd_on) begin
    ov = 4'd0;
    for (b2 = 0; b2 < cfg_lda; b2 = b2 + 1)
      if (cfg_lsb) ov[b2] = tx[ou][ob + b2];
      else         ov[cfg_lda - 1 - b2] = tx[ou][cfg_wl - 1 - ob - b2];
    if (cfg_lda == 1) ov = {2'b00, ov[0], 1'b0};
    io_o  <= #(t_v) ov;
    io_oe <= #(t_v) (cfg_lda == 4) ? 4'b1111 : (cfg_lda == 2) ? 4'b0011 : 4'b0010;
    ob = ob + cfg_lda; if (ob >= cfg_wl) begin ob = 0; ou = ou + 1; end
  end
  always @(posedge cs_n) begin rd_on = 0; ph = 9; io_oe <= #(t_v) 4'b0000; end
endmodule
