module cascade(
  input wire [31:0] v0,
  input wire [31:0] v1,
  output wire [31:0] out
);
  // lint_off MULTIPLY
  function automatic [11:0] umul12b_6b_x_6b (input reg [5:0] lhs, input reg [5:0] rhs);
    begin
      umul12b_6b_x_6b = lhs * rhs;
    end
  endfunction
  // lint_on MULTIPLY
  wire [5:0] v3;
  wire [5:0] v5;
  wire [11:0] umul_187;
  wire [5:0] v9;
  wire [5:0] v14__3;
  wire [11:0] umul_190;
  wire [5:0] v18;
  wire [5:0] v23__3;
  wire [11:0] umul_193;
  wire [5:0] v27;
  wire [5:0] v32__3;
  wire [11:0] umul_197;
  wire [12:0] v3__2;
  wire [12:0] add_202;
  wire [31:0] v34;
  assign v3 = v0[5:0];
  assign v5 = v1[5:0];
  assign umul_187 = umul12b_6b_x_6b(v3, v5);
  assign v9 = umul_187[11:6];
  assign v14__3 = v1[11:6];
  assign umul_190 = umul12b_6b_x_6b(v9, v14__3);
  assign v18 = umul_190[11:6];
  assign v23__3 = v1[17:12];
  assign umul_193 = umul12b_6b_x_6b(v18, v23__3);
  assign v27 = umul_193[11:6];
  assign v32__3 = v1[23:18];
  assign umul_197 = umul12b_6b_x_6b(v27, v32__3);
  assign v3__2 = {7'h00, v3};
  assign add_202 = {1'h0, umul_197} + v3__2;
  assign v34 = {19'h0_0000, add_202};
  assign out = v34;
endmodule
