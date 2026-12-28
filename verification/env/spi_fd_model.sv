`timescale 1ns/1ps
// Full-duplex SPI peripheral without opcode, for TEST-019. It is written from the SPI mode definition only: bit
// number n of a frame belongs to word n / cfg_wl, and both directions use the same number. It samples IO0 on the
// sample edge and changes IO1 on the other edge; with CPHA = 0 the first IO1 bit follows CS.
// tx[] holds the words to send; rx[] and n_bits hold what came in since CS fell.
module spi_fd_model (
  input  wire sck, cs_n, mosi, mosi_oe,
  output reg  miso, miso_oe
);
  reg cfg_cpol = 0, cfg_cpha = 0, cfg_lsb = 0;
  integer cfg_wl = 8;
  real t_v = 1.0;                                  // output delay; a test may change it while CS is high
  reg [31:0] tx [0:65535]; reg [31:0] rx [0:65535];
  integer n_bits = 0, n_out = 0, n_edges = 0, n_frames = 0, n_z = 0, n_low = 0;
  realtime t_mosi = 0, su_min = 1.0e9;             // shortest time from an IO0 change to the sample edge
  reg first_bit = 0;                               // IO0 just after CS fell
  function integer pos(input integer n); pos = cfg_lsb ? n % cfg_wl : cfg_wl - 1 - n % cfg_wl; endfunction
  initial begin miso = 0; miso_oe = 0; end
  task shift_out;
    begin miso <= #(t_v) tx[n_out / cfg_wl][pos(n_out)]; miso_oe <= #(t_v) 1'b1; n_out = n_out + 1; end
  endtask
  always @(mosi) t_mosi = $realtime;
  always @(negedge cs_n) begin
    n_bits = 0; n_out = 0; n_edges = 0; n_z = 0; n_low = 0; su_min = 1.0e9; n_frames = n_frames + 1;
    if (!cfg_cpha) shift_out;
    #0.05 first_bit = mosi; if (mosi_oe !== 1'b1) n_z = n_z + 1;
  end
  always @(sck) if (cs_n === 1'b0) begin
    n_edges = n_edges + 1;
    if ((sck != cfg_cpol) != cfg_cpha) begin       // sample edge: leading for CPHA = 0, trailing for CPHA = 1
      if (mosi_oe !== 1'b1) n_z = n_z + 1;
      if (mosi !== 1'b1) n_low = n_low + 1;
      if ($realtime - t_mosi < su_min) su_min = $realtime - t_mosi;
      if (n_bits % cfg_wl == 0) rx[n_bits / cfg_wl] = 32'd0;
      rx[n_bits / cfg_wl][pos(n_bits)] = mosi; n_bits = n_bits + 1;
    end else shift_out;
  end
  always @(posedge cs_n) begin miso_oe <= #(t_v) 1'b0; end
endmodule
