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
  wire [15:0] p1_umul_708_comb;
  wire [15:0] p1_umul_709_comb;
  wire [15:0] p1_umul_710_comb;
  wire [15:0] p1_umul_711_comb;
  wire [15:0] p1_umul_712_comb;
  wire [15:0] p1_umul_713_comb;
  wire [15:0] p1_umul_714_comb;
  wire [15:0] p1_umul_715_comb;
  wire [16:0] p1_add_724_comb;
  wire [16:0] p1_add_725_comb;
  wire [16:0] p1_add_726_comb;
  wire [16:0] p1_add_727_comb;
  wire [17:0] p1_v155_comb;
  wire [17:0] p1_v156_comb;
  wire [17:0] p1_v157_comb;
  wire [17:0] p1_v158_comb;
  wire [17:0] p1_add_732_comb;
  wire [17:0] p1_add_733_comb;
  wire [18:0] p1_v159_comb;
  wire [18:0] p1_v160_comb;
  wire [18:0] p1_add_737_comb;
  wire [31:0] p1_v161_comb;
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
  assign p1_umul_708_comb = umul16b_8b_x_8b(p1_v10__1_comb, p1_v18__1_comb);
  assign p1_umul_709_comb = umul16b_8b_x_8b(p1_v29__1_comb, p1_v37__1_comb);
  assign p1_umul_710_comb = umul16b_8b_x_8b(p1_v48__1_comb, p1_v56__1_comb);
  assign p1_umul_711_comb = umul16b_8b_x_8b(p1_v67__1_comb, p1_v75__1_comb);
  assign p1_umul_712_comb = umul16b_8b_x_8b(p1_v86__1_comb, p1_v94__1_comb);
  assign p1_umul_713_comb = umul16b_8b_x_8b(p1_v102__1_comb, p1_v110__1_comb);
  assign p1_umul_714_comb = umul16b_8b_x_8b(p1_v121__1_comb, p1_v129__1_comb);
  assign p1_umul_715_comb = umul16b_8b_x_8b(p1_v140__1_comb, p1_v148__1_comb);
  assign p1_add_724_comb = {1'h0, p1_umul_708_comb} + {1'h0, p1_umul_709_comb};
  assign p1_add_725_comb = {1'h0, p1_umul_710_comb} + {1'h0, p1_umul_711_comb};
  assign p1_add_726_comb = {1'h0, p1_umul_712_comb} + {1'h0, p1_umul_713_comb};
  assign p1_add_727_comb = {1'h0, p1_umul_714_comb} + {1'h0, p1_umul_715_comb};
  assign p1_v155_comb = {1'h0, p1_add_724_comb};
  assign p1_v156_comb = {1'h0, p1_add_725_comb};
  assign p1_v157_comb = {1'h0, p1_add_726_comb};
  assign p1_v158_comb = {1'h0, p1_add_727_comb};
  assign p1_add_732_comb = p1_v155_comb + p1_v156_comb;
  assign p1_add_733_comb = p1_v157_comb + p1_v158_comb;
  assign p1_v159_comb = {1'h0, p1_add_732_comb};
  assign p1_v160_comb = {1'h0, p1_add_733_comb};
  assign p1_add_737_comb = p1_v159_comb + p1_v160_comb;
  assign p1_v161_comb = {13'h0000, p1_add_737_comb};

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
