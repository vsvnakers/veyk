module check(input signed [7:0] a,b, input signed [15:0] c, output bad);
  wire signed [15:0] p = a*b;
  wire signed [16:0] z = p+c;
  wire [15:0] y;
  saturate dut(.v0(a),.v1(b),.v2(c),.out(y));
  assign bad = y != (z[16] ^ z[15] ? (z[16] ? 16'h8000 : 16'h7fff) : z[15:0]);
endmodule
