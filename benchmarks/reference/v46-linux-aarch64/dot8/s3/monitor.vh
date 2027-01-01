  reg [3:0] occupied;
  wire accept = !rst && (out_ready || !occupied[3]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[2:0], in_valid};
  end
  reg [63:0] ref0_v0;
  always @(posedge clk) if (accept) ref0_v0 <= v0;
  reg [63:0] ref0_v1;
  always @(posedge clk) if (accept) ref0_v1 <= v1;
  wire [15:0] ref0_n7 = {ref0_v0[7:0]} * {ref0_v1[7:0]};
  wire [15:0] ref0_n8 = {ref0_v0[15:8]} * {ref0_v1[15:8]};
  wire [16:0] ref0_n0 = {1'b0, ref0_n7[15:0]} + {1'b0, ref0_n8[15:0]};
  wire [15:0] ref0_n10 = {ref0_v0[31:24]} * {ref0_v1[31:24]};
  wire [15:0] ref0_n9 = {ref0_v0[23:16]} * {ref0_v1[23:16]};
  wire [16:0] ref0_n1 = {1'b0, ref0_n9[15:0]} + {1'b0, ref0_n10[15:0]};
  wire [17:0] ref0_n4 = {1'b0, ref0_n0[16:0]} + {1'b0, ref0_n1[16:0]};
  wire [15:0] ref0_n11 = {ref0_v0[39:32]} * {ref0_v1[39:32]};
  wire [15:0] ref0_n12 = {ref0_v0[47:40]} * {ref0_v1[47:40]};
  wire [16:0] ref0_n2 = {1'b0, ref0_n11[15:0]} + {1'b0, ref0_n12[15:0]};
  wire [15:0] ref0_n13 = {ref0_v0[55:48]} * {ref0_v1[55:48]};
  wire [15:0] ref0_n14 = {ref0_v0[63:56]} * {ref0_v1[63:56]};
  wire [16:0] ref0_n3 = {1'b0, ref0_n13[15:0]} + {1'b0, ref0_n14[15:0]};
  wire [17:0] ref0_n5 = {1'b0, ref0_n2[16:0]} + {1'b0, ref0_n3[16:0]};
  wire [18:0] ref0_n6 = {1'b0, ref0_n4[17:0]} + {1'b0, ref0_n5[17:0]};
  reg [63:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [63:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  wire [15:0] ref1_n7 = {ref1_v0[7:0]} * {ref1_v1[7:0]};
  wire [15:0] ref1_n8 = {ref1_v0[15:8]} * {ref1_v1[15:8]};
  wire [16:0] ref1_n0 = {1'b0, ref1_n7[15:0]} + {1'b0, ref1_n8[15:0]};
  wire [15:0] ref1_n10 = {ref1_v0[31:24]} * {ref1_v1[31:24]};
  wire [15:0] ref1_n9 = {ref1_v0[23:16]} * {ref1_v1[23:16]};
  wire [16:0] ref1_n1 = {1'b0, ref1_n9[15:0]} + {1'b0, ref1_n10[15:0]};
  wire [17:0] ref1_n4 = {1'b0, ref1_n0[16:0]} + {1'b0, ref1_n1[16:0]};
  wire [15:0] ref1_n11 = {ref1_v0[39:32]} * {ref1_v1[39:32]};
  wire [15:0] ref1_n12 = {ref1_v0[47:40]} * {ref1_v1[47:40]};
  wire [16:0] ref1_n2 = {1'b0, ref1_n11[15:0]} + {1'b0, ref1_n12[15:0]};
  wire [15:0] ref1_n13 = {ref1_v0[55:48]} * {ref1_v1[55:48]};
  wire [15:0] ref1_n14 = {ref1_v0[63:56]} * {ref1_v1[63:56]};
  wire [16:0] ref1_n3 = {1'b0, ref1_n13[15:0]} + {1'b0, ref1_n14[15:0]};
  wire [17:0] ref1_n5 = {1'b0, ref1_n2[16:0]} + {1'b0, ref1_n3[16:0]};
  wire [18:0] ref1_n6 = {1'b0, ref1_n4[17:0]} + {1'b0, ref1_n5[17:0]};
  reg [63:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [63:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  wire [15:0] ref2_n7 = {ref2_v0[7:0]} * {ref2_v1[7:0]};
  wire [15:0] ref2_n8 = {ref2_v0[15:8]} * {ref2_v1[15:8]};
  wire [16:0] ref2_n0 = {1'b0, ref2_n7[15:0]} + {1'b0, ref2_n8[15:0]};
  wire [15:0] ref2_n10 = {ref2_v0[31:24]} * {ref2_v1[31:24]};
  wire [15:0] ref2_n9 = {ref2_v0[23:16]} * {ref2_v1[23:16]};
  wire [16:0] ref2_n1 = {1'b0, ref2_n9[15:0]} + {1'b0, ref2_n10[15:0]};
  wire [17:0] ref2_n4 = {1'b0, ref2_n0[16:0]} + {1'b0, ref2_n1[16:0]};
  wire [15:0] ref2_n11 = {ref2_v0[39:32]} * {ref2_v1[39:32]};
  wire [15:0] ref2_n12 = {ref2_v0[47:40]} * {ref2_v1[47:40]};
  wire [16:0] ref2_n2 = {1'b0, ref2_n11[15:0]} + {1'b0, ref2_n12[15:0]};
  wire [15:0] ref2_n13 = {ref2_v0[55:48]} * {ref2_v1[55:48]};
  wire [15:0] ref2_n14 = {ref2_v0[63:56]} * {ref2_v1[63:56]};
  wire [16:0] ref2_n3 = {1'b0, ref2_n13[15:0]} + {1'b0, ref2_n14[15:0]};
  wire [17:0] ref2_n5 = {1'b0, ref2_n2[16:0]} + {1'b0, ref2_n3[16:0]};
  wire [18:0] ref2_n6 = {1'b0, ref2_n4[17:0]} + {1'b0, ref2_n5[17:0]};
  reg [63:0] ref3_v0;
  always @(posedge clk) if (accept) ref3_v0 <= ref2_v0;
  reg [63:0] ref3_v1;
  always @(posedge clk) if (accept) ref3_v1 <= ref2_v1;
  wire [31:0] expected;
  dot8 gold(.v0(ref3_v0), .v1(ref3_v1), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[3] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[1] || n7_s1 == ref1_n7) &&
      (!occupied[1] || n8_s1 == ref1_n8) &&
      (!occupied[1] || n10_s1 == ref1_n10) &&
      (!occupied[1] || n9_s1 == ref1_n9) &&
      (!occupied[2] || n4_s2 == ref2_n4) &&
      (!occupied[1] || n11_s1 == ref1_n11) &&
      (!occupied[1] || n12_s1 == ref1_n12) &&
      (!occupied[1] || n13_s1 == ref1_n13) &&
      (!occupied[1] || n14_s1 == ref1_n14) &&
      (!occupied[2] || n5_s2 == ref2_n5);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[3]));
