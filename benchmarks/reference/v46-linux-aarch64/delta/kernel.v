module delta(
  input wire [31:0] v0,
  input wire [31:0] v1,
  output wire [31:0] out
);
  wire [31:0] v2;
  wire [31:0] v5;
  wire [31:0] v6;
  wire [28:0] v13;
  wire [31:0] v8;
  wire [31:0] v9;
  wire [28:0] add_67;
  wire [31:0] v10;
  wire [31:0] v14;
  wire [31:0] v15;
  assign v2 = v0 - v1;
  assign v5 = {3'h0, v1[31:3]};
  assign v6 = v2 ^ v5;
  assign v13 = {13'h0000, v6[15:0]};
  assign v8 = {16'h0000, v6[15:0]};
  assign v9 = v0 | v1;
  assign add_67 = v6[31:3] + v13;
  assign v10 = v8 + v9;
  assign v14 = {add_67, v6[2:0]};
  assign v15 = v10 ^ v14;
  assign out = v15;
endmodule
