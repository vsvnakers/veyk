module butterfly(
  input wire [15:0] v0,
  input wire [15:0] v1,
  input wire [7:0] v2,
  output wire [15:0] out
);
  // lint_off SIGNED_TYPE
  // lint_off MULTIPLY
  function automatic [15:0] smul16b_16b_x_8b (input reg [15:0] lhs, input reg [7:0] rhs);
    reg signed [15:0] signed_lhs;
    reg signed [7:0] signed_rhs;
    reg signed [15:0] signed_result;
    begin
      signed_lhs = $signed(lhs);
      signed_rhs = $signed(rhs);
      signed_result = signed_lhs * signed_rhs;
      smul16b_16b_x_8b = $unsigned(signed_result);
    end
  endfunction
  // lint_on MULTIPLY
  // lint_on SIGNED_TYPE
  wire [15:0] sub_64;
  wire [15:0] add_66;
  wire [15:0] smul_67;
  wire [15:0] v6;
  assign sub_64 = v0 - v1;
  assign add_66 = v0 + v1;
  assign smul_67 = smul16b_16b_x_8b(sub_64, v2);
  assign v6 = add_66 - smul_67;
  assign out = v6;
endmodule
