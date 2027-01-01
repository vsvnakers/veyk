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
  wire [9:0] sign_ext_73;
  wire [8:0] add_76;
  wire [9:0] v4;
  wire [15:0] v2;
  wire [15:0] v8__1_associative_element;
  wire [15:0] v8__1_associative_element__1;
  wire [15:0] v8;
  assign sign_ext_73 = {{2{v0[7]}}, v0};
  assign add_76 = sign_ext_73[9:1] + sign_ext_73[8:0];
  assign v4 = {add_76, v0[0]};
  assign v2 = smul16b_8b_x_8b(v0, v0);
  assign v8__1_associative_element = v1 - {{6{v4[9]}}, v4};
  assign v8__1_associative_element__1 = v2 + 16'h0007;
  assign v8 = v8__1_associative_element + v8__1_associative_element__1;
  assign out = v8;
endmodule
