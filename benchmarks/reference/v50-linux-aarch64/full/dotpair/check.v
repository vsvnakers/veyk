module check(input [7:0] v0, input [7:0] v1, input [7:0] v2, input [7:0] v3, input [15:0] v4, output bad);
  wire [15:0] n0 = $signed(v0) * $signed(v1);
  wire [15:0] n1 = $signed(v2) * $signed(v3);
  wire [15:0] n2 = n0 + n1;
  wire [15:0] n3 = n2 + v4;
  wire [15:0] actual;
  dotpair dut(.v0(v0), .v1(v1), .v2(v2), .v3(v3), .v4(v4), .out(actual));
  assign bad = actual != n3;
endmodule
