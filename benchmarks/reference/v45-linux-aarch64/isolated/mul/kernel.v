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
  wire [15:0] p1_umul_668_comb;
  wire [15:0] p1_umul_669_comb;
  wire [15:0] p1_umul_670_comb;
  wire [15:0] p1_umul_671_comb;
  wire [15:0] p1_umul_672_comb;
  wire [15:0] p1_umul_673_comb;
  wire [15:0] p1_umul_674_comb;
  wire [15:0] p1_umul_675_comb;
  wire [16:0] p1_add_684_comb;
  wire [16:0] p1_add_685_comb;
  wire [16:0] p1_add_686_comb;
  wire [16:0] p1_add_687_comb;
  wire [17:0] p1_v154_associative_element_comb;
  wire [17:0] p1_v154_associative_element__1_comb;
  wire [17:0] p1_v154_associative_element__2_comb;
  wire [17:0] p1_v154_associative_element__3_comb;
  wire [17:0] p1_add_692_comb;
  wire [17:0] p1_add_693_comb;
  wire [18:0] p1_v154_associative_element__4_comb;
  wire [18:0] p1_v154_associative_element__5_comb;
  wire [18:0] p1_add_697_comb;
  wire [31:0] p1_v154_comb;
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
  assign p1_umul_668_comb = umul16b_8b_x_8b(p1_v10__1_comb, p1_v18__1_comb);
  assign p1_umul_669_comb = umul16b_8b_x_8b(p1_v29__1_comb, p1_v37__1_comb);
  assign p1_umul_670_comb = umul16b_8b_x_8b(p1_v48__1_comb, p1_v56__1_comb);
  assign p1_umul_671_comb = umul16b_8b_x_8b(p1_v67__1_comb, p1_v75__1_comb);
  assign p1_umul_672_comb = umul16b_8b_x_8b(p1_v86__1_comb, p1_v94__1_comb);
  assign p1_umul_673_comb = umul16b_8b_x_8b(p1_v102__1_comb, p1_v110__1_comb);
  assign p1_umul_674_comb = umul16b_8b_x_8b(p1_v121__1_comb, p1_v129__1_comb);
  assign p1_umul_675_comb = umul16b_8b_x_8b(p1_v140__1_comb, p1_v148__1_comb);
  reg [15:0] cut_p1_umul_668_comb;
  reg [15:0] cut_p1_umul_669_comb;
  reg [15:0] cut_p1_umul_670_comb;
  reg [15:0] cut_p1_umul_671_comb;
  reg [15:0] cut_p1_umul_672_comb;
  reg [15:0] cut_p1_umul_673_comb;
  reg [15:0] cut_p1_umul_674_comb;
  reg [15:0] cut_p1_umul_675_comb;
  always @ (posedge clk) if (advance) begin
    cut_p1_umul_668_comb <= p1_umul_668_comb;
    cut_p1_umul_669_comb <= p1_umul_669_comb;
    cut_p1_umul_670_comb <= p1_umul_670_comb;
    cut_p1_umul_671_comb <= p1_umul_671_comb;
    cut_p1_umul_672_comb <= p1_umul_672_comb;
    cut_p1_umul_673_comb <= p1_umul_673_comb;
    cut_p1_umul_674_comb <= p1_umul_674_comb;
    cut_p1_umul_675_comb <= p1_umul_675_comb;
  end
  assign p1_add_684_comb = {1'h0, cut_p1_umul_668_comb} + {1'h0, cut_p1_umul_669_comb};
  assign p1_add_685_comb = {1'h0, cut_p1_umul_670_comb} + {1'h0, cut_p1_umul_671_comb};
  assign p1_add_686_comb = {1'h0, cut_p1_umul_672_comb} + {1'h0, cut_p1_umul_673_comb};
  assign p1_add_687_comb = {1'h0, cut_p1_umul_674_comb} + {1'h0, cut_p1_umul_675_comb};
  assign p1_v154_associative_element_comb = {1'h0, p1_add_684_comb};
  assign p1_v154_associative_element__1_comb = {1'h0, p1_add_685_comb};
  assign p1_v154_associative_element__2_comb = {1'h0, p1_add_686_comb};
  assign p1_v154_associative_element__3_comb = {1'h0, p1_add_687_comb};
  assign p1_add_692_comb = p1_v154_associative_element_comb + p1_v154_associative_element__1_comb;
  assign p1_add_693_comb = p1_v154_associative_element__2_comb + p1_v154_associative_element__3_comb;
  assign p1_v154_associative_element__4_comb = {1'h0, p1_add_692_comb};
  assign p1_v154_associative_element__5_comb = {1'h0, p1_add_693_comb};
  assign p1_add_697_comb = p1_v154_associative_element__4_comb + p1_v154_associative_element__5_comb;
  assign p1_v154_comb = {13'h0000, p1_add_697_comb};

  // Registers for pipe stage 1:
  reg [31:0] out__output_flop;
  always @ (posedge clk) if (advance) begin
    out__output_flop <= p1_v154_comb;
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
      assert(cut_p1_umul_668_comb == $past(cut_p1_umul_668_comb));
      assert(cut_p1_umul_669_comb == $past(cut_p1_umul_669_comb));
      assert(cut_p1_umul_670_comb == $past(cut_p1_umul_670_comb));
      assert(cut_p1_umul_671_comb == $past(cut_p1_umul_671_comb));
      assert(cut_p1_umul_672_comb == $past(cut_p1_umul_672_comb));
      assert(cut_p1_umul_673_comb == $past(cut_p1_umul_673_comb));
      assert(cut_p1_umul_674_comb == $past(cut_p1_umul_674_comb));
      assert(cut_p1_umul_675_comb == $past(cut_p1_umul_675_comb));
    end else if (seen) begin
      assert(v0__input_flop == $past(v0));
      assert(v1__input_flop == $past(v1));
      assert(out__output_flop == $past(p1_v154_comb));
      assert(cut_p1_umul_668_comb == $past(p1_umul_668_comb));
      assert(cut_p1_umul_669_comb == $past(p1_umul_669_comb));
      assert(cut_p1_umul_670_comb == $past(p1_umul_670_comb));
      assert(cut_p1_umul_671_comb == $past(p1_umul_671_comb));
      assert(cut_p1_umul_672_comb == $past(p1_umul_672_comb));
      assert(cut_p1_umul_673_comb == $past(p1_umul_673_comb));
      assert(cut_p1_umul_674_comb == $past(p1_umul_674_comb));
      assert(cut_p1_umul_675_comb == $past(p1_umul_675_comb));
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
  reg [2:0] valid;
  assign out_valid = !rst && valid[2];
  assign in_ready = !rst && (!out_valid || out_ready);
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  wire data_enable = !valid[2] || out_ready;
  veyk_data data(.clk(clk), .advance(data_enable), .v0(v0), .v1(v1), .out(out));
`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    if (!rst) assert(data_enable == in_ready);
    assert(out_valid == (!rst && valid[2]));
    assert(in_ready == (!rst && (!valid[2] || out_ready)));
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
