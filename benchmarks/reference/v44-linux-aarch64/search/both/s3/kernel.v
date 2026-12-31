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
  wire [15:0] p1_umul_777_comb;
  wire [15:0] p1_umul_779_comb;
  wire [15:0] p1_umul_780_comb;
  wire [15:0] p1_umul_781_comb;
  wire [15:0] p1_umul_782_comb;
  wire [15:0] p1_umul_783_comb;
  wire [15:0] p1_umul_784_comb;
  wire [15:0] p1_umul_785_comb;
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
  assign p1_umul_777_comb = umul16b_8b_x_8b(p1_v10__2_comb, p1_v18__2_comb);
  assign p1_umul_779_comb = umul16b_8b_x_8b(p1_v29__2_comb, p1_v37__2_comb);
  assign p1_umul_780_comb = umul16b_8b_x_8b(p1_v48__2_comb, p1_v56__2_comb);
  assign p1_umul_781_comb = umul16b_8b_x_8b(p1_v67__2_comb, p1_v75__2_comb);
  assign p1_umul_782_comb = umul16b_8b_x_8b(p1_v86__2_comb, p1_v94__2_comb);
  assign p1_umul_783_comb = umul16b_8b_x_8b(p1_v105__2_comb, p1_v113__2_comb);
  assign p1_umul_784_comb = umul16b_8b_x_8b(p1_v124__2_comb, p1_v132__2_comb);
  assign p1_umul_785_comb = umul16b_8b_x_8b(p1_v140__2_comb, p1_v148__2_comb);

  // Registers for pipe stage 1:
  reg [15:0] p0_umul_549;
  reg [15:0] p0_umul_552;
  reg [15:0] p0_umul_555;
  reg [15:0] p0_umul_558;
  reg [15:0] p0_umul_561;
  reg [15:0] p0_umul_564;
  reg [15:0] p0_umul_567;
  reg [15:0] p0_umul_570;
  always @ (posedge clk) if (advance) begin
    p0_umul_549 <= p1_umul_777_comb;
    p0_umul_552 <= p1_umul_779_comb;
    p0_umul_555 <= p1_umul_780_comb;
    p0_umul_558 <= p1_umul_781_comb;
    p0_umul_561 <= p1_umul_782_comb;
    p0_umul_564 <= p1_umul_783_comb;
    p0_umul_567 <= p1_umul_784_comb;
    p0_umul_570 <= p1_umul_785_comb;
  end

  // ===== Pipe stage 2:
  wire [16:0] p2_v20_comb;
  wire [16:0] p2_v39_comb;
  wire [16:0] p2_v58_comb;
  wire [16:0] p2_v77_comb;
  wire [16:0] p2_v96_comb;
  wire [16:0] p2_v115_comb;
  wire [16:0] p2_v134_comb;
  wire [16:0] p2_v153_comb;
  wire [16:0] p2_add_732_comb;
  wire [16:0] p2_add_733_comb;
  wire [16:0] p2_add_736_comb;
  wire [16:0] p2_add_737_comb;
  wire [17:0] p2_v155_comb;
  wire [17:0] p2_v156_comb;
  wire [17:0] p2_v157_comb;
  wire [17:0] p2_v158_comb;
  wire [17:0] p2_add_774_comb;
  wire [17:0] p2_add_776_comb;
  assign p2_v20_comb = {1'h0, p0_umul_549};
  assign p2_v39_comb = {1'h0, p0_umul_552};
  assign p2_v58_comb = {1'h0, p0_umul_555};
  assign p2_v77_comb = {1'h0, p0_umul_558};
  assign p2_v96_comb = {1'h0, p0_umul_561};
  assign p2_v115_comb = {1'h0, p0_umul_564};
  assign p2_v134_comb = {1'h0, p0_umul_567};
  assign p2_v153_comb = {1'h0, p0_umul_570};
  assign p2_add_732_comb = p2_v20_comb + p2_v39_comb;
  assign p2_add_733_comb = p2_v58_comb + p2_v77_comb;
  assign p2_add_736_comb = p2_v96_comb + p2_v115_comb;
  assign p2_add_737_comb = p2_v134_comb + p2_v153_comb;
  assign p2_v155_comb = {1'h0, p2_add_732_comb};
  assign p2_v156_comb = {1'h0, p2_add_733_comb};
  assign p2_v157_comb = {1'h0, p2_add_736_comb};
  assign p2_v158_comb = {1'h0, p2_add_737_comb};
  assign p2_add_774_comb = p2_v155_comb + p2_v156_comb;
  assign p2_add_776_comb = p2_v157_comb + p2_v158_comb;

  // Registers for pipe stage 2:
  reg [17:0] p1_add_133;
  reg [17:0] p1_add_137;
  always @ (posedge clk) if (advance) begin
    p1_add_133 <= p2_add_774_comb;
    p1_add_137 <= p2_add_776_comb;
  end

  // ===== Pipe stage 3:
  wire [18:0] p3_v159_comb;
  wire [18:0] p3_v160_comb;
  wire [18:0] p3_add_771_comb;
  wire [31:0] p3_v161_comb;
  assign p3_v159_comb = {1'h0, p1_add_133};
  assign p3_v160_comb = {1'h0, p1_add_137};
  assign p3_add_771_comb = p3_v159_comb + p3_v160_comb;
  assign p3_v161_comb = {13'h0000, p3_add_771_comb};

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
      assert(p0_umul_549 == $past(p0_umul_549));
      assert(p0_umul_552 == $past(p0_umul_552));
      assert(p0_umul_555 == $past(p0_umul_555));
      assert(p0_umul_558 == $past(p0_umul_558));
      assert(p0_umul_561 == $past(p0_umul_561));
      assert(p0_umul_564 == $past(p0_umul_564));
      assert(p0_umul_567 == $past(p0_umul_567));
      assert(p0_umul_570 == $past(p0_umul_570));
      assert(p1_add_133 == $past(p1_add_133));
      assert(p1_add_137 == $past(p1_add_137));
      assert(out__output_flop == $past(out__output_flop));
    end else if (seen) begin
      assert(v0__input_flop == $past(v0));
      assert(v1__input_flop == $past(v1));
      assert(p0_umul_549 == $past(p1_umul_777_comb));
      assert(p0_umul_552 == $past(p1_umul_779_comb));
      assert(p0_umul_555 == $past(p1_umul_780_comb));
      assert(p0_umul_558 == $past(p1_umul_781_comb));
      assert(p0_umul_561 == $past(p1_umul_782_comb));
      assert(p0_umul_564 == $past(p1_umul_783_comb));
      assert(p0_umul_567 == $past(p1_umul_784_comb));
      assert(p0_umul_570 == $past(p1_umul_785_comb));
      assert(p1_add_133 == $past(p2_add_774_comb));
      assert(p1_add_137 == $past(p2_add_776_comb));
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
