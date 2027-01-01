module check(input [15:0] v0, input [15:0] v1, input [7:0] v2, output bad);
  wire [16:0] n0 = $signed(v0);
  wire [16:0] n1 = $signed(v1);
  wire [16:0] n2 = n0 - n1;
  wire [17:0] n3 = $signed(n2);
  wire [17:0] n4 = $signed(v2);
  wire [17:0] n5 = n3 + n4;
  wire [18:0] n6 = $signed(n5);
  wire [18:0] n7 = $signed(n2);
  wire [18:0] n8 = n6 + n7;
  wire [18:0] n9 = 19'd491520;
  wire [18:0] n10 = 19'd32767;
  wire [0:0] n11 = $signed(n8) < $signed(n9);
  wire [0:0] n12 = $signed(n8) > $signed(n10);
  wire [0:0] n13 = n11 | n12;
  wire [0:0] actual;
  flagmix dut(.v0(v0), .v1(v1), .v2(v2), .out(actual));
  assign bad = actual != n13;
endmodule
