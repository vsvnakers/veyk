module filter(
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [7:0] v2,
  input wire [7:0] v3,
  output wire [15:0] out
);
  // lint_off SIGNED_TYPE
  // lint_off MULTIPLY
  function automatic [15:0] smul16b_9b_x_8b (input reg [8:0] lhs, input reg [7:0] rhs);
    reg signed [8:0] signed_lhs;
    reg signed [7:0] signed_rhs;
    reg signed [15:0] signed_result;
    begin
      signed_lhs = $signed(lhs);
      signed_rhs = $signed(rhs);
      signed_result = signed_lhs * signed_rhs;
      smul16b_9b_x_8b = $unsigned(signed_result);
    end
  endfunction
  // lint_on MULTIPLY
  // lint_on SIGNED_TYPE
  wire [8:0] v4;
  wire [9:0] v6;
  wire [15:0] v5;
  wire [15:0] v7;
  assign v4 = {{1{v0[7]}}, v0} - {{1{v1[7]}}, v1};
  assign v6 = {{1{v4[8]}}, v4} + {{2{v3[7]}}, v3};
  assign v5 = smul16b_9b_x_8b(v4, v2);
  assign v7 = v5 - {{6{v6[9]}}, v6};
  assign out = v7;
endmodule
