  reg [1:0] occupied;
  wire accept = !rst && (out_ready || !occupied[1]);
  always @(posedge clk) begin
    if (rst) occupied <= 0;
    else if (accept) occupied <= {occupied[0:0], in_valid};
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
  wire [31:0] expected;
  blend gold(.v0(ref1_v0), .v1(ref1_v1), .v2(ref1_v2), .out(expected));
  (* keep *) wire invariant = (valid == occupied) &&
      (!occupied[1] || out == expected) &&
      (!occupied[0] || v0_s0 == ref0_v0) &&
      (!occupied[0] || v1_s0 == ref0_v1) &&
      (!occupied[0] || v2_s0 == ref0_v2);
  (* keep *) wire good = invariant && (in_ready == accept) &&
      (out_valid == (!rst && occupied[1]));
