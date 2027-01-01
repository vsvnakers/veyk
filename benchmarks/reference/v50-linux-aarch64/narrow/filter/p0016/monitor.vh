  reg [3:0] occupied;
  wire accept = !rst && (out_ready || !occupied[3]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[2:0], in_valid};
  end
  reg [7:0] ref0_v0;
  always @(posedge clk) if (accept) ref0_v0 <= v0;
  reg [7:0] ref0_v1;
  always @(posedge clk) if (accept) ref0_v1 <= v1;
  reg [7:0] ref0_v2;
  always @(posedge clk) if (accept) ref0_v2 <= v2;
  reg [7:0] ref0_v3;
  always @(posedge clk) if (accept) ref0_v3 <= v3;
  wire [8:0] ref0_n2 = {ref0_v0[7:7], ref0_v0[7:0]} - {ref0_v1[7:7], ref0_v1[7:0]};
  wire [9:0] ref0_n0 = {ref0_n2[8:8], ref0_n2[8:0]} + {ref0_v3[7:7], ref0_v3[7:7], ref0_v3[7:0]};
  wire [15:0] ref0_n1 = $signed({ref0_n2[8:0]}) * $signed({ref0_v2[7:0]});
  wire [15:0] ref0_n3 = {ref0_n1[15:0]} - {ref0_n0[9:9], ref0_n0[9:9], ref0_n0[9:9], ref0_n0[9:9], ref0_n0[9:9], ref0_n0[9:9], ref0_n0[9:0]};
  reg [7:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [7:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  reg [7:0] ref1_v2;
  always @(posedge clk) if (accept) ref1_v2 <= ref0_v2;
  reg [7:0] ref1_v3;
  always @(posedge clk) if (accept) ref1_v3 <= ref0_v3;
  wire [8:0] ref1_n2 = {ref1_v0[7:7], ref1_v0[7:0]} - {ref1_v1[7:7], ref1_v1[7:0]};
  wire [9:0] ref1_n0 = {ref1_n2[8:8], ref1_n2[8:0]} + {ref1_v3[7:7], ref1_v3[7:7], ref1_v3[7:0]};
  wire [15:0] ref1_n1 = $signed({ref1_n2[8:0]}) * $signed({ref1_v2[7:0]});
  wire [15:0] ref1_n3 = {ref1_n1[15:0]} - {ref1_n0[9:9], ref1_n0[9:9], ref1_n0[9:9], ref1_n0[9:9], ref1_n0[9:9], ref1_n0[9:9], ref1_n0[9:0]};
  reg [7:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [7:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  reg [7:0] ref2_v2;
  always @(posedge clk) if (accept) ref2_v2 <= ref1_v2;
  reg [7:0] ref2_v3;
  always @(posedge clk) if (accept) ref2_v3 <= ref1_v3;
  wire [8:0] ref2_n2 = {ref2_v0[7:7], ref2_v0[7:0]} - {ref2_v1[7:7], ref2_v1[7:0]};
  wire [9:0] ref2_n0 = {ref2_n2[8:8], ref2_n2[8:0]} + {ref2_v3[7:7], ref2_v3[7:7], ref2_v3[7:0]};
  wire [15:0] ref2_n1 = $signed({ref2_n2[8:0]}) * $signed({ref2_v2[7:0]});
  wire [15:0] ref2_n3 = {ref2_n1[15:0]} - {ref2_n0[9:9], ref2_n0[9:9], ref2_n0[9:9], ref2_n0[9:9], ref2_n0[9:9], ref2_n0[9:9], ref2_n0[9:0]};
  reg [7:0] ref3_v0;
  always @(posedge clk) if (accept) ref3_v0 <= ref2_v0;
  reg [7:0] ref3_v1;
  always @(posedge clk) if (accept) ref3_v1 <= ref2_v1;
  reg [7:0] ref3_v2;
  always @(posedge clk) if (accept) ref3_v2 <= ref2_v2;
  reg [7:0] ref3_v3;
  always @(posedge clk) if (accept) ref3_v3 <= ref2_v3;
  wire [15:0] expected;
  filter gold(.v0(ref3_v0), .v1(ref3_v1), .v2(ref3_v2), .v3(ref3_v3), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[3] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[0] || v2_s0 == ref0_v2) &&
      (!occupied[1] || v2_s1 == ref1_v2) &&
      (!occupied[2] || v2_s2 == ref2_v2) &&
      (!occupied[0] || v3_s0 == ref0_v3) &&
      (!occupied[1] || v3_s1 == ref1_v3) &&
      (!occupied[1] || n2_s1 == ref1_n2) &&
      (!occupied[2] || n2_s2 == ref2_n2) &&
      (!occupied[2] || n0_s2 == ref2_n0);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[3]));
