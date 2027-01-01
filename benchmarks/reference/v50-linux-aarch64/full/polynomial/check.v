module check(input [7:0] v0, input [15:0] v1, output bad);
  wire [10:0] n0 = $signed(v0);
  wire [8:0] n1 = n0[1 +: 9];
  wire [8:0] n2 = n0[0 +: 9];
  wire [8:0] n3 = n1 + n2;
  wire [0:0] n4 = v0[0 +: 1];
  wire [9:0] n5 = {n3, n4};
  wire [15:0] n6 = 16'd7;
  wire [15:0] n7 = $signed(v0) * $signed(v0);
  wire [15:0] n8 = $signed(n5);
  wire [15:0] n9 = v1 + n6;
  wire [15:0] n10 = n7 - n8;
  wire [15:0] n11 = n9 + n10;
  wire [15:0] actual;
  polynomial dut(.v0(v0), .v1(v1), .out(actual));
  assign bad = actual != n11;
endmodule
