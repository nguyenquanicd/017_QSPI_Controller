`timescale 1ns/1ps
// Original behavioral model of a serial NOR flash (not derived from a vendor model).
//   SPI modes 0 and 3, MSB first. Opcode, address and data lanes follow the opcode; after QPIEN (35h)
//   every phase uses four lanes until QPIEX (F5h).
//   Reads:   03 13 0B 0C 3B 3C BB BC 6B 6C EB EC (the second of each pair has four address bytes)
//   Program: 02 12 A2 D2 32 38          Erase: 20 21 (4 KiB) D8 DC (64 KiB)
//   Others:  06 WREN, 04 WRDI, 05 RDSR (bit 0 WIP, bit 1 WEL), 9F RDID, 35 QPIEN, F5 QPIEX
//   Program and erase need WEL, set WIP for a while and act only when CS rises on a byte boundary.
//   n_viol counts protocol violations by the host: unknown opcode, truncated phase, command while busy.
module nor_flash_model #(
  parameter integer ADDR_W = 17,
  parameter real    T_V    = 1.0,      // clock low to output valid, ns
  parameter real    T_PP   = 3000.0,   // page program time, ns
  parameter real    T_SE   = 8000.0    // erase time, ns
) (
  input  wire       sck,
  input  wire       cs_n,
  input  wire [3:0] io_i,
  output reg  [3:0] io_o,
  output reg  [3:0] io_oe
);
  localparam [2:0] P_OP = 0, P_ADDR = 1, P_MODE = 2, P_DUMMY = 3, P_DATA = 4, P_IGN = 5;
  localparam [3:0] K_NONE = 0, K_READ = 1, K_PROG = 2, K_SE = 3, K_BE = 4, K_WREN = 5, K_WRDI = 6,
                   K_RDSR = 7, K_RDID = 8, K_QEN = 9, K_QEX = 10;
  reg [7:0] mem [0:(1<<ADDR_W)-1];
  reg [7:0] page [0:255]; reg page_v [0:255];
  integer n_viol = 0, n_prog = 0, n_erase = 0, n_noaccept = 0, n_cmd = 0;
  reg wel = 0, wip = 0, qpi = 0;
  reg [2:0] ph; reg [3:0] kind; integer al, dl, abits, mbits, dummy, cnt, nbyte, i;
  reg [31:0] acc, addr; reg [7:0] op, mode_bits = 0, obyte; integer obit; reg rd_on;
  real wip_time; event ev_busy;
  real t_v = T_V;                      // a test may change it while CS is high

  function [7:0] init_byte(input integer a);
    init_byte = (a * 8'h1D) ^ (a >> 8) ^ (a >> 13) ^ 8'h5A;
  endfunction
  initial begin
    for (i = 0; i < (1<<ADDR_W); i = i + 1) mem[i] = init_byte(i);
    io_oe = 0; io_o = 0; ph = P_IGN; rd_on = 0;
  end

  task decode;
    begin
      al = 1; dl = 1; abits = 0; mbits = 0; dummy = 0; kind = K_NONE;
      case (op)
        8'h03, 8'h13: begin kind = K_READ; abits = 24; end
        8'h0B, 8'h0C: begin kind = K_READ; abits = 24; dummy = 8; end
        8'h3B, 8'h3C: begin kind = K_READ; abits = 24; dummy = 8; dl = 2; end
        8'hBB, 8'hBC: begin kind = K_READ; abits = 24; mbits = 8; al = 2; dl = 2; end
        8'h6B, 8'h6C: begin kind = K_READ; abits = 24; dummy = 8; dl = 4; end
        8'hEB, 8'hEC: begin kind = K_READ; abits = 24; mbits = 8; dummy = 4; al = 4; dl = 4; end
        8'h02, 8'h12: begin kind = K_PROG; abits = 24; end
        8'hA2: begin kind = K_PROG; abits = 24; dl = 2; end
        8'hD2: begin kind = K_PROG; abits = 24; al = 2; dl = 2; end
        8'h32: begin kind = K_PROG; abits = 24; dl = 4; end
        8'h38: begin kind = K_PROG; abits = 24; al = 4; dl = 4; end
        8'h20, 8'h21: begin kind = K_SE; abits = 24; end
        8'hD8, 8'hDC: begin kind = K_BE; abits = 24; end
        8'h06: kind = K_WREN; 8'h04: kind = K_WRDI; 8'h05: kind = K_RDSR; 8'h9F: kind = K_RDID;
        8'h35: kind = K_QEN;  8'hF5: kind = K_QEX;
        default: begin kind = K_NONE; n_viol = n_viol + 1; $display("  FLASH: unknown opcode %h", op); end
      endcase
      case (op) 8'h13, 8'h0C, 8'h3C, 8'hBC, 8'h6C, 8'hEC, 8'h12, 8'h21, 8'hDC: abits = 32; default: ; endcase
      if (qpi) begin al = 4; dl = 4; end
      if (wip && kind != K_RDSR) begin
        n_viol = n_viol + 1; kind = K_NONE; $display("  FLASH: opcode %h while busy", op);
      end
    end
  endtask

  task next_phase;                       // called on the sample edge that ends a phase
    begin
      cnt = 0; acc = 0;
      if (ph == P_OP && abits != 0) ph = P_ADDR;
      else if (ph <= P_ADDR && mbits != 0) ph = P_MODE;
      else if (ph <= P_MODE && dummy != 0) ph = P_DUMMY;
      else if (kind == K_READ || kind == K_RDSR || kind == K_RDID) begin
        ph = P_DATA; rd_on = 1; obit = 0; nbyte = 0;
      end else if (kind == K_PROG) begin ph = P_DATA; nbyte = 0; end
      else ph = P_IGN;
    end
  endtask

  task shift_in(input integer l);
    begin
      case (l) 4: acc = {acc[27:0], io_i}; 2: acc = {acc[29:0], io_i[1:0]}; default: acc = {acc[30:0], io_i[0]}; endcase
      cnt = cnt + l;
    end
  endtask

  always @(negedge cs_n) begin
    ph = P_OP; cnt = 0; acc = 0; rd_on = 0; kind = K_NONE; n_cmd = n_cmd + 1; nbyte = 0;
    for (i = 0; i < 256; i = i + 1) page_v[i] = 0;
  end

  always @(posedge sck) if (!cs_n) case (ph)
    P_OP:    begin shift_in(qpi ? 4 : 1); if (cnt == 8) begin op = acc[7:0]; decode; next_phase; end end
    P_ADDR:  begin shift_in(al); if (cnt == abits) begin addr = acc; next_phase; end end
    P_MODE:  begin shift_in(al); if (cnt == mbits) begin mode_bits = acc[7:0]; next_phase; end end
    P_DUMMY: begin cnt = cnt + 1; if (cnt == dummy) next_phase; end
    P_DATA:  if (!rd_on) begin
               shift_in(dl);
               if (cnt == 8) begin                    // wraps inside the 256-byte page
                 page[(addr + nbyte) & 255] = acc[7:0]; page_v[(addr + nbyte) & 255] = 1;
                 nbyte = nbyte + 1; cnt = 0; acc = 0;
               end
             end
    default: if (kind != K_NONE) begin cnt = cnt + 1; end   // extra clocks after a complete command
  endcase

  always @(negedge sck) if (!cs_n && rd_on) begin
    if (obit == 0) begin
      case (kind)
        K_RDSR:  obyte = {6'd0, wel, wip};
        K_RDID:  obyte = (nbyte == 0) ? 8'hC5 : (nbyte == 1) ? 8'h40 : 8'h14;
        default: obyte = mem[(addr + nbyte) & ((1<<ADDR_W)-1)];
      endcase
      nbyte = nbyte + 1;
    end
    case (dl)
      4: begin io_o <= #(t_v) obyte[7 - obit -: 4]; io_oe <= #(t_v) 4'b1111; end
      2: begin io_o <= #(t_v) {2'b00, obyte[7 - obit -: 2]}; io_oe <= #(t_v) 4'b0011; end
      default: begin io_o <= #(t_v) {2'b00, obyte[7 - obit], 1'b0}; io_oe <= #(t_v) 4'b0010; end
    endcase
    obit = (obit + dl) % 8;
  end

  always @(posedge cs_n) begin
    io_oe <= #(t_v) 4'b0000; rd_on = 0;
    if (ph == P_OP || ph == P_ADDR || ph == P_MODE || ph == P_DUMMY ||
        (ph == P_DATA && kind == K_PROG && cnt != 0) || (ph == P_IGN && kind != K_NONE && cnt != 0)) begin
      if ($time > 0) begin
        n_viol = n_viol + 1; $display("  FLASH: truncated command, opcode %h phase %0d count %0d", op, ph, cnt);
      end
    end else case (kind)
      K_WREN: wel = 1;
      K_WRDI: wel = 0;
      K_QEN:  qpi = 1;
      K_QEX:  qpi = 0;
      K_PROG, K_SE, K_BE:
        if (!wel) n_noaccept = n_noaccept + 1;
        else begin
          wip = 1; wel = 0;
          if (kind == K_PROG) begin
            n_prog = n_prog + 1;
            for (i = 0; i < 256; i = i + 1) if (page_v[i])
              mem[(addr & ((1<<ADDR_W)-256)) | i] = mem[(addr & ((1<<ADDR_W)-256)) | i] & page[i];
          end else begin
            n_erase = n_erase + 1;
            for (i = 0; i < ((kind == K_SE) ? 4096 : 65536); i = i + 1)
              mem[(addr & ((1<<ADDR_W)-1) & ~((kind == K_SE) ? 4095 : 65535)) | i] = 8'hFF;
          end
          wip_time = (kind == K_PROG) ? T_PP : T_SE;
          -> ev_busy;
        end
      default: ;
    endcase
  end
  always @(ev_busy) begin #(wip_time); wip = 0; end
endmodule
