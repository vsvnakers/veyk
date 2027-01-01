  reg [2:0] occupied;
  wire accept = !rst && (out_ready || !occupied[2]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[1:0], in_valid};
  end
  reg [7:0] ref0_v0;
  always @(posedge clk) if (accept) ref0_v0 <= v0;
  reg [7:0] ref0_v1;
  always @(posedge clk) if (accept) ref0_v1 <= v1;
  reg [15:0] ref0_v2;
  always @(posedge clk) if (accept) ref0_v2 <= v2;
  wire [15:0] ref0_n1 = $signed({ref0_v0[7:0]}) * $signed({ref0_v1[7:0]});
  wire [16:0] ref0_n0 = {ref0_n1[15:15], ref0_n1[15:0]} + {ref0_v2[15:15], ref0_v2[15:0]};
  reg [7:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [7:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  reg [15:0] ref1_v2;
  always @(posedge clk) if (accept) ref1_v2 <= ref0_v2;
  wire [15:0] ref1_n1 = $signed({ref1_v0[7:0]}) * $signed({ref1_v1[7:0]});
  wire [16:0] ref1_n0 = {ref1_n1[15:15], ref1_n1[15:0]} + {ref1_v2[15:15], ref1_v2[15:0]};
  reg [7:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [7:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  reg [15:0] ref2_v2;
  always @(posedge clk) if (accept) ref2_v2 <= ref1_v2;
  wire [16:0] expected;
  mac gold(.v0(ref2_v0), .v1(ref2_v1), .v2(ref2_v2), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[2] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[0] || v2_s0 == ref0_v2) &&
      (!occupied[1] || v2_s1 == ref1_v2) &&
      (!occupied[1] || n1_s1 == ref1_n1);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[2]));
