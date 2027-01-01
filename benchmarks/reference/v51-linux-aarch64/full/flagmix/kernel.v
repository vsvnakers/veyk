module flagmix(
  input wire [15:0] v0,
  input wire [15:0] v1,
  input wire [7:0] v2,
  output wire out
);
  wire [16:0] sub_68;
  wire [31:0] v3;
  wire [17:0] add_73;
  wire [18:0] add_76;
  assign sub_68 = {{1{v0[15]}}, v0} - {{1{v1[15]}}, v1};
  assign v3 = {{15{sub_68[16]}}, sub_68};
  assign add_73 = v3[17:0] + {{10{v2[7]}}, v2};
  assign add_76 = {{1{add_73[17]}}, add_73} + v3[18:0];
  assign out = $signed(add_76) < $signed(19'h7_8000) | $signed(add_76) > $signed(19'h0_7fff);
endmodule
