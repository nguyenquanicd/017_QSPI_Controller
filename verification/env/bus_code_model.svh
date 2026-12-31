// Bus code of section 6.7, bit by bit from its definition: polynomial 0x07, start value 0, first covered bit first, inverted.
  function [7:0] crc8(input [127:0] d, input integer n);
    integer k; reg [7:0] c; begin c = 0; for (k = n - 1; k >= 0; k = k - 1) c = {c[6:0], 1'b0} ^ ((c[7] ^ d[k]) ? 8'h07 : 8'h00); crc8 = ~c; end
  endfunction
