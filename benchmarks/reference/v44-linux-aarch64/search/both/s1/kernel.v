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
  wire [15:0] p1_umul_700_comb;
  wire [15:0] p1_umul_701_comb;
  wire [15:0] p1_umul_702_comb;
  wire [15:0] p1_umul_703_comb;
  wire [15:0] p1_umul_704_comb;
  wire [15:0] p1_umul_705_comb;
  wire [15:0] p1_umul_706_comb;
  wire [15:0] p1_umul_707_comb;
  wire [16:0] p1_v20_comb;
  wire [16:0] p1_v39_comb;
  wire [16:0] p1_v58_comb;
  wire [16:0] p1_v77_comb;
  wire [16:0] p1_v96_comb;
  wire [16:0] p1_v115_comb;
  wire [16:0] p1_v134_comb;
  wire [16:0] p1_v153_comb;
  wire [16:0] p1_add_716_comb;
  wire [16:0] p1_add_717_comb;
  wire [16:0] p1_add_718_comb;
  wire [16:0] p1_add_719_comb;
  wire [17:0] p1_v155_comb;
  wire [17:0] p1_v156_comb;
  wire [17:0] p1_v157_comb;
  wire [17:0] p1_v158_comb;
  wire [17:0] p1_add_724_comb;
  wire [17:0] p1_add_725_comb;
  wire [18:0] p1_v159_comb;
  wire [18:0] p1_v160_comb;
  wire [18:0] p1_add_729_comb;
  wire [31:0] p1_v161_comb;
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
  assign p1_umul_700_comb = umul16b_8b_x_8b(p1_v10__2_comb, p1_v18__2_comb);
  assign p1_umul_701_comb = umul16b_8b_x_8b(p1_v29__2_comb, p1_v37__2_comb);
  assign p1_umul_702_comb = umul16b_8b_x_8b(p1_v48__2_comb, p1_v56__2_comb);
  assign p1_umul_703_comb = umul16b_8b_x_8b(p1_v67__2_comb, p1_v75__2_comb);
  assign p1_umul_704_comb = umul16b_8b_x_8b(p1_v86__2_comb, p1_v94__2_comb);
  assign p1_umul_705_comb = umul16b_8b_x_8b(p1_v105__2_comb, p1_v113__2_comb);
  assign p1_umul_706_comb = umul16b_8b_x_8b(p1_v124__2_comb, p1_v132__2_comb);
  assign p1_umul_707_comb = umul16b_8b_x_8b(p1_v140__2_comb, p1_v148__2_comb);
  assign p1_v20_comb = {1'h0, p1_umul_700_comb};
  assign p1_v39_comb = {1'h0, p1_umul_701_comb};
  assign p1_v58_comb = {1'h0, p1_umul_702_comb};
  assign p1_v77_comb = {1'h0, p1_umul_703_comb};
  assign p1_v96_comb = {1'h0, p1_umul_704_comb};
  assign p1_v115_comb = {1'h0, p1_umul_705_comb};
  assign p1_v134_comb = {1'h0, p1_umul_706_comb};
  assign p1_v153_comb = {1'h0, p1_umul_707_comb};
  assign p1_add_716_comb = p1_v20_comb + p1_v39_comb;
  assign p1_add_717_comb = p1_v58_comb + p1_v77_comb;
  assign p1_add_718_comb = p1_v96_comb + p1_v115_comb;
  assign p1_add_719_comb = p1_v134_comb + p1_v153_comb;
  assign p1_v155_comb = {1'h0, p1_add_716_comb};
  assign p1_v156_comb = {1'h0, p1_add_717_comb};
  assign p1_v157_comb = {1'h0, p1_add_718_comb};
  assign p1_v158_comb = {1'h0, p1_add_719_comb};
  assign p1_add_724_comb = p1_v155_comb + p1_v156_comb;
  assign p1_add_725_comb = p1_v157_comb + p1_v158_comb;
  assign p1_v159_comb = {1'h0, p1_add_724_comb};
  assign p1_v160_comb = {1'h0, p1_add_725_comb};
  assign p1_add_729_comb = p1_v159_comb + p1_v160_comb;
  assign p1_v161_comb = {13'h0000, p1_add_729_comb};

  // Registers for pipe stage 1:
  reg [31:0] out__output_flop;
  always @ (posedge clk) if (advance) begin
    out__output_flop <= p1_v161_comb;
  end
  assign out = out__output_flop;
`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    if (seen && !$past(advance)) begin
      assert(v0__input_flop == $past(v0__input_flop));
      assert(v1__input_flop == $past(v1__input_flop));
      assert(out__output_flop == $past(out__output_flop));
    end else if (seen) begin
      assert(v0__input_flop == $past(v0));
      assert(v1__input_flop == $past(v1));
      assert(out__output_flop == $past(p1_v161_comb));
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
  reg [1:0] valid;
  assign out_valid = !rst && valid[1];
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
    assert(out_valid == (!rst && valid[1]));
    assert(in_ready == (!rst && (!valid[1] || out_ready)));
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
