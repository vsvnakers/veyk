module cascade(
  input wire [31:0] v0,
  input wire [31:0] v1,
  output wire [31:0] out
);
  // lint_off MULTIPLY
  function automatic [15:0] umul16b_8b_x_8b (input reg [7:0] lhs, input reg [7:0] rhs);
    begin
      umul16b_8b_x_8b = lhs * rhs;
    end
  endfunction
  // lint_on MULTIPLY
  wire [7:0] v3;
  wire [7:0] v5;
  wire [15:0] umul_169;
  wire [7:0] v9;
  wire [7:0] v14__3;
  wire [15:0] umul_172;
  wire [7:0] v18;
  wire [7:0] v23__3;
  wire [15:0] umul_175;
  wire [7:0] v27;
  wire [7:0] v30;
  wire [15:0] umul_179;
  wire [16:0] v3__2;
  wire [16:0] add_184;
  wire [31:0] v32;
  assign v3 = v0[7:0];
  assign v5 = v1[7:0];
  assign umul_169 = umul16b_8b_x_8b(v3, v5);
  assign v9 = umul_169[15:8];
  assign v14__3 = v1[15:8];
  assign umul_172 = umul16b_8b_x_8b(v9, v14__3);
  assign v18 = umul_172[15:8];
  assign v23__3 = v1[23:16];
  assign umul_175 = umul16b_8b_x_8b(v18, v23__3);
  assign v27 = umul_175[15:8];
  assign v30 = v1[31:24];
  assign umul_179 = umul16b_8b_x_8b(v27, v30);
  assign v3__2 = {9'h000, v3};
  assign add_184 = {1'h0, umul_179} + v3__2;
  assign v32 = {15'h0000, add_184};
  assign out = v32;
endmodule
