module satprod(
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [7:0] v2,
  input wire [15:0] v3,
  output wire [15:0] out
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
  wire [8:0] sub_101;
  wire [16:0] smul_105;
  wire [16:0] sub_106;
  wire [17:0] add_109;
  assign sub_101 = {{1{v0[7]}}, v0} - {{1{v1[7]}}, v1};
  assign smul_105 = smul17b_9b_x_8b(sub_101, v2);
  assign sub_106 = {{1{v3[15]}}, v3} - {{8{sub_101[8]}}, sub_101};
  assign add_109 = {{1{smul_105[16]}}, smul_105} + {{1{sub_106[16]}}, sub_106};
  assign out = $signed(add_109) < $signed(18'h3_8000) ? 16'h8000 : ($signed(add_109) > $signed(18'h0_7fff) ? 16'h7fff : add_109[15:0]);
endmodule
