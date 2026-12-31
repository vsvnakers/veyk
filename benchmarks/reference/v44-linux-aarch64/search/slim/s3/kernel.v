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
  wire [7:0] p1_v10__2_comb;
  wire [7:0] p1_v18__2_comb;
  wire [7:0] p1_v29__2_comb;
  wire [7:0] p1_v37__2_comb;
  wire [7:0] p1_v48__2_comb;
  wire [7:0] p1_v56__2_comb;
  wire [7:0] p1_v67__2_comb;
  wire [7:0] p1_v75__2_comb;
  wire [7:0] p1_v86__2_comb;
  wire [7:0] p1_v94__2_comb;
  wire [7:0] p1_v105__2_comb;
  wire [7:0] p1_v113__2_comb;
  wire [7:0] p1_v124__2_comb;
  wire [7:0] p1_v132__2_comb;
  wire [7:0] p1_v140__2_comb;
  wire [7:0] p1_v148__2_comb;
  wire [15:0] p1_v20_comb;
  wire [15:0] p1_umul_809_comb;
  wire [15:0] p1_umul_810_comb;
  wire [15:0] p1_umul_811_comb;
  wire [15:0] p1_umul_812_comb;
  wire [15:0] p1_umul_814_comb;
  wire [15:0] p1_umul_815_comb;
  wire [15:0] p1_umul_816_comb;
  assign p1_v10__2_comb = v0__input_flop[7:0];
  assign p1_v18__2_comb = v1__input_flop[7:0];
  assign p1_v29__2_comb = v0__input_flop[15:8];
  assign p1_v37__2_comb = v1__input_flop[15:8];
  assign p1_v48__2_comb = v0__input_flop[23:16];
  assign p1_v56__2_comb = v1__input_flop[23:16];
  assign p1_v67__2_comb = v0__input_flop[31:24];
  assign p1_v75__2_comb = v1__input_flop[31:24];
  assign p1_v86__2_comb = v0__input_flop[39:32];
  assign p1_v94__2_comb = v1__input_flop[39:32];
  assign p1_v105__2_comb = v0__input_flop[47:40];
  assign p1_v113__2_comb = v1__input_flop[47:40];
  assign p1_v124__2_comb = v0__input_flop[55:48];
  assign p1_v132__2_comb = v1__input_flop[55:48];
  assign p1_v140__2_comb = v0__input_flop[63:56];
  assign p1_v148__2_comb = v1__input_flop[63:56];
  assign p1_v20_comb = umul16b_8b_x_8b(p1_v10__2_comb, p1_v18__2_comb);
  assign p1_umul_809_comb = umul16b_8b_x_8b(p1_v29__2_comb, p1_v37__2_comb);
  assign p1_umul_810_comb = umul16b_8b_x_8b(p1_v48__2_comb, p1_v56__2_comb);
  assign p1_umul_811_comb = umul16b_8b_x_8b(p1_v67__2_comb, p1_v75__2_comb);
  assign p1_umul_812_comb = umul16b_8b_x_8b(p1_v86__2_comb, p1_v94__2_comb);
  assign p1_umul_814_comb = umul16b_8b_x_8b(p1_v105__2_comb, p1_v113__2_comb);
  assign p1_umul_815_comb = umul16b_8b_x_8b(p1_v124__2_comb, p1_v132__2_comb);
  assign p1_umul_816_comb = umul16b_8b_x_8b(p1_v140__2_comb, p1_v148__2_comb);

  // Registers for pipe stage 1:
  reg [15:0] p0_v20;
  reg [15:0] p0_umul_486;
  reg [15:0] p0_umul_489;
  reg [15:0] p0_umul_492;
  reg [15:0] p0_umul_495;
  reg [15:0] p0_umul_498;
  reg [15:0] p0_umul_501;
  reg [15:0] p0_umul_508;
  always @ (posedge clk) if (advance) begin
    p0_v20 <= p1_v20_comb;
    p0_umul_486 <= p1_umul_809_comb;
    p0_umul_489 <= p1_umul_810_comb;
    p0_umul_492 <= p1_umul_811_comb;
    p0_umul_495 <= p1_umul_812_comb;
    p0_umul_498 <= p1_umul_814_comb;
    p0_umul_501 <= p1_umul_815_comb;
    p0_umul_508 <= p1_umul_816_comb;
  end

  // ===== Pipe stage 2:
  wire [16:0] p2_v21_comb;
  wire [16:0] p2_v39_comb;
  wire [16:0] p2_add_754_comb;
  wire [16:0] p2_v115__1_comb;
  wire [16:0] p2_v134__1_comb;
  wire [17:0] p2_v40_comb;
  wire [17:0] p2_v58_comb;
  wire [16:0] p2_add_772_comb;
  wire [17:0] p2_v59_comb;
  wire [17:0] p2_v77_comb;
  wire [17:0] p2_v153__1_comb;
  wire [17:0] p2_add_805_comb;
  wire [17:0] p2_add_817_comb;
  assign p2_v21_comb = {1'h0, p0_v20};
  assign p2_v39_comb = {1'h0, p0_umul_486};
  assign p2_add_754_comb = p2_v21_comb + p2_v39_comb;
  assign p2_v115__1_comb = {1'h0, p0_umul_498};
  assign p2_v134__1_comb = {1'h0, p0_umul_501};
  assign p2_v40_comb = {1'h0, p2_add_754_comb};
  assign p2_v58_comb = {2'h0, p0_umul_489};
  assign p2_add_772_comb = p2_v115__1_comb + p2_v134__1_comb;
  assign p2_v59_comb = p2_v40_comb + p2_v58_comb;
  assign p2_v77_comb = {2'h0, p0_umul_492};
  assign p2_v153__1_comb = {2'h0, p0_umul_508};
  assign p2_add_805_comb = p2_v59_comb + p2_v77_comb;
  assign p2_add_817_comb = p2_v153__1_comb + {1'h0, p2_add_772_comb};

  // Registers for pipe stage 2:
  reg [17:0] p1_add_74;
  reg [15:0] p1_umul_495;
  reg [17:0] p1_add_682;
  always @ (posedge clk) if (advance) begin
    p1_add_74 <= p2_add_805_comb;
    p1_umul_495 <= p0_umul_495;
    p1_add_682 <= p2_add_817_comb;
  end

  // ===== Pipe stage 3:
  wire [18:0] p3_v78_comb;
  wire [18:0] p3_v96_comb;
  wire [18:0] p3_add_773_comb;
  wire [18:0] p3_add_802_comb;
  wire [31:0] p3_v154_comb;
  assign p3_v78_comb = {1'h0, p1_add_74};
  assign p3_v96_comb = {3'h0, p1_umul_495};
  assign p3_add_773_comb = p3_v78_comb + p3_v96_comb;
  assign p3_add_802_comb = p3_add_773_comb + {1'h0, p1_add_682};
  assign p3_v154_comb = {13'h0000, p3_add_802_comb};

  // Registers for pipe stage 3:
  reg [31:0] out__output_flop;
  always @ (posedge clk) if (advance) begin
    out__output_flop <= p3_v154_comb;
  end
  assign out = out__output_flop;
`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    if (seen && !$past(advance)) begin
      assert(v0__input_flop == $past(v0__input_flop));
      assert(v1__input_flop == $past(v1__input_flop));
      assert(p0_v20 == $past(p0_v20));
      assert(p0_umul_486 == $past(p0_umul_486));
      assert(p0_umul_489 == $past(p0_umul_489));
      assert(p0_umul_492 == $past(p0_umul_492));
      assert(p0_umul_495 == $past(p0_umul_495));
      assert(p0_umul_498 == $past(p0_umul_498));
      assert(p0_umul_501 == $past(p0_umul_501));
      assert(p0_umul_508 == $past(p0_umul_508));
      assert(p1_add_74 == $past(p1_add_74));
      assert(p1_umul_495 == $past(p1_umul_495));
      assert(p1_add_682 == $past(p1_add_682));
      assert(out__output_flop == $past(out__output_flop));
    end else if (seen) begin
      assert(v0__input_flop == $past(v0));
      assert(v1__input_flop == $past(v1));
      assert(p0_v20 == $past(p1_v20_comb));
      assert(p0_umul_486 == $past(p1_umul_809_comb));
      assert(p0_umul_489 == $past(p1_umul_810_comb));
      assert(p0_umul_492 == $past(p1_umul_811_comb));
      assert(p0_umul_495 == $past(p1_umul_812_comb));
      assert(p0_umul_498 == $past(p1_umul_814_comb));
      assert(p0_umul_501 == $past(p1_umul_815_comb));
      assert(p0_umul_508 == $past(p1_umul_816_comb));
      assert(p1_add_74 == $past(p2_add_805_comb));
      assert(p1_umul_495 == $past(p0_umul_495));
      assert(p1_add_682 == $past(p2_add_817_comb));
      assert(out__output_flop == $past(p3_v154_comb));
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
