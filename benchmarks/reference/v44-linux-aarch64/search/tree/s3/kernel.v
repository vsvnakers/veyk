module veyk_data(
  input wire clk, advance,
  input wire [63:0] v0,
  input wire [63:0] v1,
  output wire [31:0] out
);
  // lint_off MULTIPLY
  function automatic [15:0] umul16b_8b_x_8b (input reg [7:0] lhs, input reg [7:0] rhs);
    begin
      umul16b_8b_x_8b = lhs * rhs;
    end
  endfunction
  // lint_on MULTIPLY

  // ===== Pipe stage 0:

  // Registers for pipe stage 0:
  reg [63:0] v0__input_flop;
  reg [63:0] v1__input_flop;
  always @ (posedge clk) if (advance) begin
    v0__input_flop <= v0;
    v1__input_flop <= v1;
  end

  // ===== Pipe stage 1:
  wire [7:0] p1_v10__1_comb;
  wire [7:0] p1_v18__1_comb;
  wire [7:0] p1_v29__1_comb;
  wire [7:0] p1_v37__1_comb;
  wire [7:0] p1_v48__1_comb;
  wire [7:0] p1_v56__1_comb;
  wire [7:0] p1_v67__1_comb;
  wire [7:0] p1_v75__1_comb;
  wire [7:0] p1_v86__1_comb;
  wire [7:0] p1_v94__1_comb;
  wire [7:0] p1_v102__1_comb;
  wire [7:0] p1_v110__1_comb;
  wire [7:0] p1_v121__1_comb;
  wire [7:0] p1_v129__1_comb;
  wire [7:0] p1_v140__1_comb;
  wire [7:0] p1_v148__1_comb;
  wire [15:0] p1_umul_785_comb;
  wire [15:0] p1_umul_787_comb;
  wire [15:0] p1_umul_788_comb;
  wire [15:0] p1_umul_789_comb;
  wire [15:0] p1_umul_790_comb;
  wire [15:0] p1_umul_791_comb;
  wire [15:0] p1_umul_792_comb;
  wire [15:0] p1_umul_793_comb;
  assign p1_v10__1_comb = v0__input_flop[7:0];
  assign p1_v18__1_comb = v1__input_flop[7:0];
  assign p1_v29__1_comb = v0__input_flop[15:8];
  assign p1_v37__1_comb = v1__input_flop[15:8];
  assign p1_v48__1_comb = v0__input_flop[23:16];
  assign p1_v56__1_comb = v1__input_flop[23:16];
  assign p1_v67__1_comb = v0__input_flop[31:24];
  assign p1_v75__1_comb = v1__input_flop[31:24];
  assign p1_v86__1_comb = v0__input_flop[39:32];
  assign p1_v94__1_comb = v1__input_flop[39:32];
  assign p1_v102__1_comb = v0__input_flop[47:40];
  assign p1_v110__1_comb = v1__input_flop[47:40];
  assign p1_v121__1_comb = v0__input_flop[55:48];
  assign p1_v129__1_comb = v1__input_flop[55:48];
  assign p1_v140__1_comb = v0__input_flop[63:56];
  assign p1_v148__1_comb = v1__input_flop[63:56];
  assign p1_umul_785_comb = umul16b_8b_x_8b(p1_v10__1_comb, p1_v18__1_comb);
  assign p1_umul_787_comb = umul16b_8b_x_8b(p1_v29__1_comb, p1_v37__1_comb);
  assign p1_umul_788_comb = umul16b_8b_x_8b(p1_v48__1_comb, p1_v56__1_comb);
  assign p1_umul_789_comb = umul16b_8b_x_8b(p1_v67__1_comb, p1_v75__1_comb);
  assign p1_umul_790_comb = umul16b_8b_x_8b(p1_v86__1_comb, p1_v94__1_comb);
  assign p1_umul_791_comb = umul16b_8b_x_8b(p1_v102__1_comb, p1_v110__1_comb);
  assign p1_umul_792_comb = umul16b_8b_x_8b(p1_v121__1_comb, p1_v129__1_comb);
  assign p1_umul_793_comb = umul16b_8b_x_8b(p1_v140__1_comb, p1_v148__1_comb);

  // Registers for pipe stage 1:
  reg [15:0] p0_umul_521;
  reg [15:0] p0_umul_523;
  reg [15:0] p0_umul_525;
  reg [15:0] p0_umul_527;
  reg [15:0] p0_umul_529;
  reg [15:0] p0_umul_531;
  reg [15:0] p0_umul_533;
  reg [15:0] p0_umul_535;
  always @ (posedge clk) if (advance) begin
    p0_umul_521 <= p1_umul_785_comb;
    p0_umul_523 <= p1_umul_787_comb;
    p0_umul_525 <= p1_umul_788_comb;
    p0_umul_527 <= p1_umul_789_comb;
    p0_umul_529 <= p1_umul_790_comb;
    p0_umul_531 <= p1_umul_791_comb;
    p0_umul_533 <= p1_umul_792_comb;
    p0_umul_535 <= p1_umul_793_comb;
  end

  // ===== Pipe stage 2:
  wire [16:0] p2_add_740_comb;
  wire [16:0] p2_add_741_comb;
  wire [16:0] p2_add_744_comb;
  wire [16:0] p2_add_745_comb;
  wire [17:0] p2_v155_comb;
  wire [17:0] p2_v156_comb;
  wire [17:0] p2_v157_comb;
  wire [17:0] p2_v158_comb;
  wire [17:0] p2_add_782_comb;
  wire [17:0] p2_add_784_comb;
  assign p2_add_740_comb = {1'h0, p0_umul_521} + {1'h0, p0_umul_523};
  assign p2_add_741_comb = {1'h0, p0_umul_525} + {1'h0, p0_umul_527};
  assign p2_add_744_comb = {1'h0, p0_umul_529} + {1'h0, p0_umul_531};
  assign p2_add_745_comb = {1'h0, p0_umul_533} + {1'h0, p0_umul_535};
  assign p2_v155_comb = {1'h0, p2_add_740_comb};
  assign p2_v156_comb = {1'h0, p2_add_741_comb};
  assign p2_v157_comb = {1'h0, p2_add_744_comb};
  assign p2_v158_comb = {1'h0, p2_add_745_comb};
  assign p2_add_782_comb = p2_v155_comb + p2_v156_comb;
  assign p2_add_784_comb = p2_v157_comb + p2_v158_comb;

  // Registers for pipe stage 2:
  reg [17:0] p1_add_351;
  reg [17:0] p1_add_355;
  always @ (posedge clk) if (advance) begin
    p1_add_351 <= p2_add_782_comb;
    p1_add_355 <= p2_add_784_comb;
  end

  // ===== Pipe stage 3:
  wire [18:0] p3_v159_comb;
  wire [18:0] p3_v160_comb;
  wire [18:0] p3_add_779_comb;
  wire [31:0] p3_v161_comb;
  assign p3_v159_comb = {1'h0, p1_add_351};
  assign p3_v160_comb = {1'h0, p1_add_355};
  assign p3_add_779_comb = p3_v159_comb + p3_v160_comb;
  assign p3_v161_comb = {13'h0000, p3_add_779_comb};

  // Registers for pipe stage 3:
  reg [31:0] out__output_flop;
  always @ (posedge clk) if (advance) begin
    out__output_flop <= p3_v161_comb;
  end
  assign out = out__output_flop;
`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    if (seen && !$past(advance)) begin
      assert(v0__input_flop == $past(v0__input_flop));
      assert(v1__input_flop == $past(v1__input_flop));
      assert(p0_umul_521 == $past(p0_umul_521));
      assert(p0_umul_523 == $past(p0_umul_523));
      assert(p0_umul_525 == $past(p0_umul_525));
      assert(p0_umul_527 == $past(p0_umul_527));
      assert(p0_umul_529 == $past(p0_umul_529));
      assert(p0_umul_531 == $past(p0_umul_531));
      assert(p0_umul_533 == $past(p0_umul_533));
      assert(p0_umul_535 == $past(p0_umul_535));
      assert(p1_add_351 == $past(p1_add_351));
      assert(p1_add_355 == $past(p1_add_355));
      assert(out__output_flop == $past(out__output_flop));
    end else if (seen) begin
      assert(v0__input_flop == $past(v0));
      assert(v1__input_flop == $past(v1));
      assert(p0_umul_521 == $past(p1_umul_785_comb));
      assert(p0_umul_523 == $past(p1_umul_787_comb));
      assert(p0_umul_525 == $past(p1_umul_788_comb));
      assert(p0_umul_527 == $past(p1_umul_789_comb));
      assert(p0_umul_529 == $past(p1_umul_790_comb));
      assert(p0_umul_531 == $past(p1_umul_791_comb));
      assert(p0_umul_533 == $past(p1_umul_792_comb));
      assert(p0_umul_535 == $past(p1_umul_793_comb));
      assert(p1_add_351 == $past(p2_add_782_comb));
      assert(p1_add_355 == $past(p2_add_784_comb));
      assert(out__output_flop == $past(p3_v161_comb));
    end
  end
`endif
endmodule

module dot8(
  input wire clk, rst, in_valid, out_ready,
  input wire [63:0] v0,
  input wire [63:0] v1,
  output wire in_ready, out_valid,
  output wire [31:0] out
);
  reg [3:0] valid;
  assign out_valid = !rst && valid[3];
  assign in_ready = !rst && (!out_valid || out_ready);
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  veyk_data data(.clk(clk), .advance(in_ready), .v0(v0), .v1(v1), .out(out));
`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    assert(out_valid == (!rst && valid[3]));
    assert(in_ready == (!rst && (!valid[3] || out_ready)));
    if (seen) begin
      if ($past(rst)) assert(valid == 0);
      else if ($past(out_valid && !out_ready)) begin
        assert(valid == $past(valid));
        assert(out == $past(out));
      end else begin
        assert(valid == (($past(valid) << 1) | $past(in_valid)));
      end
    end
  end
`endif
endmodule
