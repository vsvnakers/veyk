  reg [3:0] occupied;
  wire accept = !rst && (out_ready || !occupied[3]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[2:0], in_valid};
  end
  reg [31:0] ref0_v0;
  always @(posedge clk) if (accept) ref0_v0 <= v0;
  reg [31:0] ref0_v1;
  always @(posedge clk) if (accept) ref0_v1 <= v1;
  reg [31:0] ref0_v2;
  always @(posedge clk) if (accept) ref0_v2 <= v2;
  wire [15:0] ref0_n2 = {ref0_v0[7:0]} * {ref0_v1[7:0]};
  wire [15:0] ref0_n3 = {ref0_n2[11:4]} * {ref0_v2[7:0]};
  wire [16:0] ref0_n0 = {1'b0, ref0_n2[15:0]} + {1'b0, ref0_n3[15:0]};
  wire [7:0] ref0_n4 = {ref0_n0[12:5]} ^ {ref0_v2[7:0]};
  wire [17:0] ref0_n1 = {1'b0, ref0_n0[16:13], ref0_n4[7:0], ref0_n0[4:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref0_v0[7:0]};
  reg [31:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [31:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  reg [31:0] ref1_v2;
  always @(posedge clk) if (accept) ref1_v2 <= ref0_v2;
  wire [15:0] ref1_n2 = {ref1_v0[7:0]} * {ref1_v1[7:0]};
  wire [15:0] ref1_n3 = {ref1_n2[11:4]} * {ref1_v2[7:0]};
  wire [16:0] ref1_n0 = {1'b0, ref1_n2[15:0]} + {1'b0, ref1_n3[15:0]};
  wire [7:0] ref1_n4 = {ref1_n0[12:5]} ^ {ref1_v2[7:0]};
  wire [17:0] ref1_n1 = {1'b0, ref1_n0[16:13], ref1_n4[7:0], ref1_n0[4:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref1_v0[7:0]};
  reg [31:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [31:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  reg [31:0] ref2_v2;
  always @(posedge clk) if (accept) ref2_v2 <= ref1_v2;
  wire [15:0] ref2_n2 = {ref2_v0[7:0]} * {ref2_v1[7:0]};
  wire [15:0] ref2_n3 = {ref2_n2[11:4]} * {ref2_v2[7:0]};
  wire [16:0] ref2_n0 = {1'b0, ref2_n2[15:0]} + {1'b0, ref2_n3[15:0]};
  wire [7:0] ref2_n4 = {ref2_n0[12:5]} ^ {ref2_v2[7:0]};
  wire [17:0] ref2_n1 = {1'b0, ref2_n0[16:13], ref2_n4[7:0], ref2_n0[4:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref2_v0[7:0]};
  reg [31:0] ref3_v0;
  always @(posedge clk) if (accept) ref3_v0 <= ref2_v0;
  reg [31:0] ref3_v1;
  always @(posedge clk) if (accept) ref3_v1 <= ref2_v1;
  reg [31:0] ref3_v2;
  always @(posedge clk) if (accept) ref3_v2 <= ref2_v2;
  wire [31:0] expected;
  blend gold(.v0(ref3_v0), .v1(ref3_v1), .v2(ref3_v2), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[3] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[1] || v0_s1 == ref1_v0) &&
      (!occupied[2] || v0_s2 == ref2_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[0] || v2_s0 == ref0_v2) &&
      (!occupied[1] || v2_s1 == ref1_v2) &&
      (!occupied[2] || v2_s2 == ref2_v2) &&
      (!occupied[1] || n2_s1 == ref1_n2) &&
      (!occupied[2] || n2_s2 == ref2_n2) &&
      (!occupied[2] || n3_s2 == ref2_n3);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[3]));
