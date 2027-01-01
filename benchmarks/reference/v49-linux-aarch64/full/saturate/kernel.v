module saturate(
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [15:0] v2,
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
  wire [15:0] smul_72;
  wire [16:0] add_76;
  assign smul_72 = smul16b_8b_x_8b(v0, v1);
  assign add_76 = {{1{smul_72[15]}}, smul_72} + {{1{v2[15]}}, v2};
  assign out = $signed(add_76) < $signed(17'h1_8000) ? 16'h8000 : ($signed(add_76) > $signed(17'h0_7fff) ? 16'h7fff : add_76[15:0]);
endmodule
