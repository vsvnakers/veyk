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
  wire [8:0] sub_59;
  wire [9:0] add_64;
  wire [15:0] smul_65;
  wire [15:0] v7;
  assign sub_59 = {{1{v0[7]}}, v0} - {{1{v1[7]}}, v1};
  assign add_64 = {{1{sub_59[8]}}, sub_59} + {{2{v3[7]}}, v3};
  assign smul_65 = smul16b_9b_x_8b(sub_59, v2);
  assign v7 = smul_65 - {{6{add_64[9]}}, add_64};
  assign out = v7;
endmodule
