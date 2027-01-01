module satmix(
  input wire [15:0] v0,
  input wire [15:0] v1,
  input wire [7:0] v2,
  output wire [15:0] out
);
  wire [16:0] sub_85;
  wire [31:0] v3;
  wire [17:0] add_90;
  wire [18:0] add_93;
  assign sub_85 = {{1{v0[15]}}, v0} - {{1{v1[15]}}, v1};
  assign v3 = {{15{sub_85[16]}}, sub_85};
  assign add_90 = v3[17:0] + {{10{v2[7]}}, v2};
  assign add_93 = {{1{add_90[17]}}, add_90} + v3[18:0];
  assign out = $signed(add_93) < $signed(19'h7_8000) ? 16'h8000 : ($signed(add_93) > $signed(19'h0_7fff) ? 16'h7fff : add_93[15:0]);
endmodule
