module flagprod(
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [7:0] v2,
  input wire [15:0] v3,
  output wire out
);
  // lint_off SIGNED_TYPE
  // lint_off MULTIPLY
  function automatic [16:0] smul17b_9b_x_8b (input reg [8:0] lhs, input reg [7:0] rhs);
    reg signed [8:0] signed_lhs;
    reg signed [7:0] signed_rhs;
    reg signed [16:0] signed_result;
    begin
      signed_lhs = $signed(lhs);
      signed_rhs = $signed(rhs);
      signed_result = signed_lhs * signed_rhs;
      smul17b_9b_x_8b = $unsigned(signed_result);
    end
  endfunction
  // lint_on MULTIPLY
  // lint_on SIGNED_TYPE
  wire [8:0] sub_82;
  wire [16:0] smul_86;
  wire [16:0] sub_87;
  wire [17:0] add_90;
  assign sub_82 = {{1{v0[7]}}, v0} - {{1{v1[7]}}, v1};
  assign smul_86 = smul17b_9b_x_8b(sub_82, v2);
  assign sub_87 = {{1{v3[15]}}, v3} - {{8{sub_82[8]}}, sub_82};
  assign add_90 = {{1{smul_86[16]}}, smul_86} + {{1{sub_87[16]}}, sub_87};
  assign out = $signed(add_90) < $signed(18'h3_8000) | $signed(add_90) > $signed(18'h0_7fff);
endmodule
