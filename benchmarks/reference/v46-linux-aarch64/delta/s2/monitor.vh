  reg [2:0] occupied;
  wire accept = !rst && (out_ready || !occupied[2]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[1:0], in_valid};
  end
  reg [31:0] ref0_v0;
  always @(posedge clk) if (accept) ref0_v0 <= v0;
  reg [31:0] ref0_v1;
  always @(posedge clk) if (accept) ref0_v1 <= v1;
  wire [31:0] ref0_n3 = {ref0_v0[31:0]} - {ref0_v1[31:0]};
  wire [31:0] ref0_n4 = {ref0_n3[31:0]} ^ {1'b0, 1'b0, 1'b0, ref0_v1[31:3]};
  wire [28:0] ref0_n0 = {ref0_n4[31:3]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref0_n4[15:0]};
  wire [31:0] ref0_n2 = {ref0_v0[31:0]} | {ref0_v1[31:0]};
  wire [31:0] ref0_n1 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref0_n4[15:0]} + {ref0_n2[31:0]};
  wire [31:0] ref0_n5 = {ref0_n1[31:0]} ^ {ref0_n0[28:0], ref0_n4[2:0]};
  reg [31:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [31:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  wire [31:0] ref1_n3 = {ref1_v0[31:0]} - {ref1_v1[31:0]};
  wire [31:0] ref1_n4 = {ref1_n3[31:0]} ^ {1'b0, 1'b0, 1'b0, ref1_v1[31:3]};
  wire [28:0] ref1_n0 = {ref1_n4[31:3]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref1_n4[15:0]};
  wire [31:0] ref1_n2 = {ref1_v0[31:0]} | {ref1_v1[31:0]};
  wire [31:0] ref1_n1 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref1_n4[15:0]} + {ref1_n2[31:0]};
  wire [31:0] ref1_n5 = {ref1_n1[31:0]} ^ {ref1_n0[28:0], ref1_n4[2:0]};
  reg [31:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [31:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  wire [31:0] expected;
  delta gold(.v0(ref2_v0), .v1(ref2_v1), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[2] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[1] || n4_s1 == ref1_n4) &&
      (!occupied[1] || n2_s1 == ref1_n2);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[2]));
