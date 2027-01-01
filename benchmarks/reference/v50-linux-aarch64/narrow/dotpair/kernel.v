module dotpair(
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [7:0] v2,
  input wire [7:0] v3,
  input wire [15:0] v4,
  output wire [15:0] out
);
  // lint_off SIGNED_TYPE
  // lint_off MULTIPLY
  function automatic [15:0] smul16b_8b_x_8b (input reg [7:0] lhs, input reg [7:0] rhs);
    reg signed [7:0] signed_lhs;
    reg signed [7:0] signed_rhs;
    reg signed [15:0] signed_result;
    begin
      signed_lhs = $signed(lhs);
      signed_rhs = $signed(rhs);
      signed_result = signed_lhs * signed_rhs;
      smul16b_8b_x_8b = $unsigned(signed_result);
    end
  endfunction
  // lint_on MULTIPLY
  // lint_on SIGNED_TYPE
  wire [15:0] v5;
  wire [15:0] v6;
  wire [15:0] v7;
  wire [15:0] v8;
  assign v5 = smul16b_8b_x_8b(v0, v1);
  assign v6 = smul16b_8b_x_8b(v2, v3);
  assign v7 = v5 + v6;
  assign v8 = v7 + v4;
  assign out = v8;
endmodule
