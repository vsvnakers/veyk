module accumulate(
  input wire [31:0] v0,
  input wire [31:0] v1,
  input wire [31:0] v2,
  output wire [31:0] out
);
  wire [31:0] v3;
  wire [2:0] v22__2;
  wire [28:0] v6__1;
  wire [31:0] v6;
  wire [31:0] v7;
  wire [31:0] v8;
  wire [31:0] v11;
  wire [31:0] v12;
  wire [31:0] v13;
  wire [31:0] v16;
  wire [31:0] v17;
  wire [31:0] v18;
  wire [28:0] v21;
  wire [28:0] v22__1;
  wire [31:0] v22;
  wire [31:0] v23;
  wire [31:0] v24;
  assign v3 = v0 + v1;
  assign v22__2 = 3'h0;
  assign v6__1 = v3[31:3];
  assign v6 = {v22__2, v6__1};
  assign v7 = v6 ^ v2;
  assign v8 = v7 + v0;
  assign v11 = {5'h00, v8[31:5]};
  assign v12 = v11 ^ v0;
  assign v13 = v12 + v1;
  assign v16 = {4'h0, v13[31:4]};
  assign v17 = v16 ^ v1;
  assign v18 = v17 + v2;
  assign v21 = v18[31:3];
  assign v22__1 = v21 ^ v6__1;
  assign v22 = {v22__2, v22__1};
  assign v23 = v22 + v0;
  assign v24 = v23 ^ v11;
  assign out = v24;
endmodule
