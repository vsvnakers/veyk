module check(input [15:0] v0, input [15:0] v1, input [7:0] v2, output bad);
  wire [15:0] n0 = v0 - v1;
  wire [15:0] n1 = v0 + v1;
  wire [15:0] n2 = $signed(n0) * $signed(v2);
  wire [15:0] n3 = n1 - n2;
  wire [15:0] actual;
  butterfly dut(.v0(v0), .v1(v1), .v2(v2), .out(actual));
  assign bad = actual != n3;
endmodule
