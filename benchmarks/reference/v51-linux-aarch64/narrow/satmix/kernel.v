module satmix(
  input wire [15:0] v0,
  input wire [15:0] v1,
  input wire [7:0] v2,
  output wire [15:0] out
);
  wire [16:0] v3;
  wire [17:0] v4;
  wire [18:0] v5;
  assign v3 = {{1{v0[15]}}, v0} - {{1{v1[15]}}, v1};
  assign v4 = {{1{v3[16]}}, v3} + {{10{v2[7]}}, v2};
  assign v5 = {{1{v4[17]}}, v4} + {{2{v3[16]}}, v3};
  assign out = $signed(v5) < $signed(19'h7_8000) ? 16'h8000 : ($signed(v5) > $signed(19'h0_7fff) ? 16'h7fff : v5[15:0]);
endmodule
