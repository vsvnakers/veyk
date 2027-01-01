module check(input [7:0] v0, input [7:0] v1, input [7:0] v2, input [7:0] v3, output bad);
  wire [8:0] n0 = $signed(v0);
  wire [8:0] n1 = $signed(v1);
  wire [8:0] n2 = n0 - n1;
  wire [9:0] n3 = $signed(n2);
  wire [9:0] n4 = $signed(v3);
  wire [9:0] n5 = n3 + n4;
  wire [15:0] n6 = $signed(n2) * $signed(v2);
  wire [15:0] n7 = $signed(n5);
  wire [15:0] n8 = n6 - n7;
  wire [15:0] actual;
  filter dut(.v0(v0), .v1(v1), .v2(v2), .v3(v3), .out(actual));
  assign bad = actual != n8;
endmodule
