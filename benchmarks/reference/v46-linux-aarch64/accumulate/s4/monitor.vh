  reg [4:0] occupied;
  wire accept = !rst && (out_ready || !occupied[4]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[3:0], in_valid};
  end
  reg [31:0] ref0_v0;
  always @(posedge clk) if (accept) ref0_v0 <= v0;
  reg [31:0] ref0_v1;
  always @(posedge clk) if (accept) ref0_v1 <= v1;
  reg [31:0] ref0_v2;
  always @(posedge clk) if (accept) ref0_v2 <= v2;
  wire [31:0] ref0_n0 = {ref0_v0[31:0]} + {ref0_v1[31:0]};
  wire [31:0] ref0_n5 = {1'b0, 1'b0, 1'b0, ref0_n0[31:3]} ^ {ref0_v2[31:0]};
  wire [31:0] ref0_n1 = {ref0_n5[31:0]} + {ref0_v0[31:0]};
  wire [31:0] ref0_n6 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref0_n1[31:5]} ^ {ref0_v0[31:0]};
  wire [31:0] ref0_n2 = {ref0_n6[31:0]} + {ref0_v1[31:0]};
  wire [31:0] ref0_n7 = {1'b0, 1'b0, 1'b0, 1'b0, ref0_n2[31:4]} ^ {ref0_v1[31:0]};
  wire [31:0] ref0_n3 = {ref0_n7[31:0]} + {ref0_v2[31:0]};
  wire [28:0] ref0_n8 = {ref0_n3[31:3]} ^ {ref0_n0[31:3]};
  wire [31:0] ref0_n4 = {1'b0, 1'b0, 1'b0, ref0_n8[28:0]} + {ref0_v0[31:0]};
  wire [31:0] ref0_n9 = {ref0_n4[31:0]} ^ {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref0_n1[31:5]};
  reg [31:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [31:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  reg [31:0] ref1_v2;
  always @(posedge clk) if (accept) ref1_v2 <= ref0_v2;
  wire [31:0] ref1_n0 = {ref1_v0[31:0]} + {ref1_v1[31:0]};
  wire [31:0] ref1_n5 = {1'b0, 1'b0, 1'b0, ref1_n0[31:3]} ^ {ref1_v2[31:0]};
  wire [31:0] ref1_n1 = {ref1_n5[31:0]} + {ref1_v0[31:0]};
  wire [31:0] ref1_n6 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref1_n1[31:5]} ^ {ref1_v0[31:0]};
  wire [31:0] ref1_n2 = {ref1_n6[31:0]} + {ref1_v1[31:0]};
  wire [31:0] ref1_n7 = {1'b0, 1'b0, 1'b0, 1'b0, ref1_n2[31:4]} ^ {ref1_v1[31:0]};
  wire [31:0] ref1_n3 = {ref1_n7[31:0]} + {ref1_v2[31:0]};
  wire [28:0] ref1_n8 = {ref1_n3[31:3]} ^ {ref1_n0[31:3]};
  wire [31:0] ref1_n4 = {1'b0, 1'b0, 1'b0, ref1_n8[28:0]} + {ref1_v0[31:0]};
  wire [31:0] ref1_n9 = {ref1_n4[31:0]} ^ {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref1_n1[31:5]};
  reg [31:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [31:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  reg [31:0] ref2_v2;
  always @(posedge clk) if (accept) ref2_v2 <= ref1_v2;
  wire [31:0] ref2_n0 = {ref2_v0[31:0]} + {ref2_v1[31:0]};
  wire [31:0] ref2_n5 = {1'b0, 1'b0, 1'b0, ref2_n0[31:3]} ^ {ref2_v2[31:0]};
  wire [31:0] ref2_n1 = {ref2_n5[31:0]} + {ref2_v0[31:0]};
  wire [31:0] ref2_n6 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref2_n1[31:5]} ^ {ref2_v0[31:0]};
  wire [31:0] ref2_n2 = {ref2_n6[31:0]} + {ref2_v1[31:0]};
  wire [31:0] ref2_n7 = {1'b0, 1'b0, 1'b0, 1'b0, ref2_n2[31:4]} ^ {ref2_v1[31:0]};
  wire [31:0] ref2_n3 = {ref2_n7[31:0]} + {ref2_v2[31:0]};
  wire [28:0] ref2_n8 = {ref2_n3[31:3]} ^ {ref2_n0[31:3]};
  wire [31:0] ref2_n4 = {1'b0, 1'b0, 1'b0, ref2_n8[28:0]} + {ref2_v0[31:0]};
  wire [31:0] ref2_n9 = {ref2_n4[31:0]} ^ {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref2_n1[31:5]};
  reg [31:0] ref3_v0;
  always @(posedge clk) if (accept) ref3_v0 <= ref2_v0;
  reg [31:0] ref3_v1;
  always @(posedge clk) if (accept) ref3_v1 <= ref2_v1;
  reg [31:0] ref3_v2;
  always @(posedge clk) if (accept) ref3_v2 <= ref2_v2;
  wire [31:0] ref3_n0 = {ref3_v0[31:0]} + {ref3_v1[31:0]};
  wire [31:0] ref3_n5 = {1'b0, 1'b0, 1'b0, ref3_n0[31:3]} ^ {ref3_v2[31:0]};
  wire [31:0] ref3_n1 = {ref3_n5[31:0]} + {ref3_v0[31:0]};
  wire [31:0] ref3_n6 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref3_n1[31:5]} ^ {ref3_v0[31:0]};
  wire [31:0] ref3_n2 = {ref3_n6[31:0]} + {ref3_v1[31:0]};
  wire [31:0] ref3_n7 = {1'b0, 1'b0, 1'b0, 1'b0, ref3_n2[31:4]} ^ {ref3_v1[31:0]};
  wire [31:0] ref3_n3 = {ref3_n7[31:0]} + {ref3_v2[31:0]};
  wire [28:0] ref3_n8 = {ref3_n3[31:3]} ^ {ref3_n0[31:3]};
  wire [31:0] ref3_n4 = {1'b0, 1'b0, 1'b0, ref3_n8[28:0]} + {ref3_v0[31:0]};
  wire [31:0] ref3_n9 = {ref3_n4[31:0]} ^ {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref3_n1[31:5]};
  reg [31:0] ref4_v0;
  always @(posedge clk) if (accept) ref4_v0 <= ref3_v0;
  reg [31:0] ref4_v1;
  always @(posedge clk) if (accept) ref4_v1 <= ref3_v1;
  reg [31:0] ref4_v2;
  always @(posedge clk) if (accept) ref4_v2 <= ref3_v2;
  wire [31:0] expected;
  accumulate gold(.v0(ref4_v0), .v1(ref4_v1), .v2(ref4_v2), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[4] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[1] || v0_s1 == ref1_v0) &&
      (!occupied[2] || v0_s2 == ref2_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[1] || v1_s1 == ref1_v1) &&
      (!occupied[0] || v2_s0 == ref0_v2) &&
      (!occupied[1] || v2_s1 == ref1_v2) &&
      (!occupied[2] || v2_s2 == ref2_v2) &&
      (!occupied[1] || n0_s1 == ref1_n0) &&
      (!occupied[2] || n0_s2 == ref2_n0) &&
      (!occupied[1] || n1_s1 == ref1_n1) &&
      (!occupied[2] || n1_s2 == ref2_n1) &&
      (!occupied[3] || n1_s3 == ref3_n1) &&
      (!occupied[2] || n7_s2 == ref2_n7) &&
      (!occupied[3] || n4_s3 == ref3_n4);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[4]));
