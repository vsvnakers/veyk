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
  wire [15:0] ref0_n1 = {ref0_v0[7:0]} * {ref0_v1[7:0]};
  wire [15:0] ref0_n2 = {ref0_n1[15:8]} * {ref0_v1[15:8]};
  wire [15:0] ref0_n3 = {ref0_n2[15:8]} * {ref0_v1[23:16]};
  wire [15:0] ref0_n4 = {ref0_n3[15:8]} * {ref0_v1[31:24]};
  wire [16:0] ref0_n0 = {1'b0, ref0_n4[15:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref0_v0[7:0]};
  reg [31:0] ref1_v0;
  always @(posedge clk) if (accept) ref1_v0 <= ref0_v0;
  reg [31:0] ref1_v1;
  always @(posedge clk) if (accept) ref1_v1 <= ref0_v1;
  wire [15:0] ref1_n1 = {ref1_v0[7:0]} * {ref1_v1[7:0]};
  wire [15:0] ref1_n2 = {ref1_n1[15:8]} * {ref1_v1[15:8]};
  wire [15:0] ref1_n3 = {ref1_n2[15:8]} * {ref1_v1[23:16]};
  wire [15:0] ref1_n4 = {ref1_n3[15:8]} * {ref1_v1[31:24]};
  wire [16:0] ref1_n0 = {1'b0, ref1_n4[15:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref1_v0[7:0]};
  reg [31:0] ref2_v0;
  always @(posedge clk) if (accept) ref2_v0 <= ref1_v0;
  reg [31:0] ref2_v1;
  always @(posedge clk) if (accept) ref2_v1 <= ref1_v1;
  wire [15:0] ref2_n1 = {ref2_v0[7:0]} * {ref2_v1[7:0]};
  wire [15:0] ref2_n2 = {ref2_n1[15:8]} * {ref2_v1[15:8]};
  wire [15:0] ref2_n3 = {ref2_n2[15:8]} * {ref2_v1[23:16]};
  wire [15:0] ref2_n4 = {ref2_n3[15:8]} * {ref2_v1[31:24]};
  wire [16:0] ref2_n0 = {1'b0, ref2_n4[15:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref2_v0[7:0]};
  reg [31:0] ref3_v0;
  always @(posedge clk) if (accept) ref3_v0 <= ref2_v0;
  reg [31:0] ref3_v1;
  always @(posedge clk) if (accept) ref3_v1 <= ref2_v1;
  wire [15:0] ref3_n1 = {ref3_v0[7:0]} * {ref3_v1[7:0]};
  wire [15:0] ref3_n2 = {ref3_n1[15:8]} * {ref3_v1[15:8]};
  wire [15:0] ref3_n3 = {ref3_n2[15:8]} * {ref3_v1[23:16]};
  wire [15:0] ref3_n4 = {ref3_n3[15:8]} * {ref3_v1[31:24]};
  wire [16:0] ref3_n0 = {1'b0, ref3_n4[15:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, ref3_v0[7:0]};
  reg [31:0] ref4_v0;
  always @(posedge clk) if (accept) ref4_v0 <= ref3_v0;
  reg [31:0] ref4_v1;
  always @(posedge clk) if (accept) ref4_v1 <= ref3_v1;
  wire [31:0] expected;
  cascade gold(.v0(ref4_v0), .v1(ref4_v1), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[4] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[1] || v0_s1 == ref1_v0) &&
      (!occupied[2] || v0_s2 == ref2_v0) &&
      (!occupied[3] || v0_s3 == ref3_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[1] || v1_s1 == ref1_v1) &&
      (!occupied[2] || v1_s2 == ref2_v1) &&
      (!occupied[3] || v1_s3 == ref3_v1) &&
      (!occupied[1] || n1_s1 == ref1_n1) &&
      (!occupied[2] || n2_s2 == ref2_n2) &&
      (!occupied[3] || n3_s3 == ref3_n3);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[4]));
