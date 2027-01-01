module polynomial(
  input wire [7:0] v0,
  input wire [15:0] v1,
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
  wire [10:0] sign_ext_92;
  wire [8:0] add_95;
  wire [9:0] concat_97;
  wire [15:0] smul_100;
  wire [15:0] v8__1_associative_element;
  wire [15:0] v8__1_associative_element__1;
  wire [15:0] v8;
  assign sign_ext_92 = {{3{v0[7]}}, v0};
  assign add_95 = sign_ext_92[9:1] + sign_ext_92[8:0];
  assign concat_97 = {add_95, v0[0]};
  assign smul_100 = smul16b_8b_x_8b(v0, v0);
  assign v8__1_associative_element = v1 + 16'h0007;
  assign v8__1_associative_element__1 = smul_100 - {{6{concat_97[9]}}, concat_97};
  assign v8 = v8__1_associative_element + v8__1_associative_element__1;
  assign out = v8;
endmodule
