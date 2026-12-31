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
  wire [15:0] p1_umul_745_comb;
  wire [15:0] p1_umul_747_comb;
  wire [15:0] p1_umul_748_comb;
  wire [15:0] p1_umul_749_comb;
  wire [15:0] p1_umul_750_comb;
  wire [15:0] p1_umul_751_comb;
  wire [15:0] p1_umul_752_comb;
  wire [15:0] p1_umul_753_comb;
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
  assign p1_umul_745_comb = umul16b_8b_x_8b(p1_v10__1_comb, p1_v18__1_comb);
  assign p1_umul_747_comb = umul16b_8b_x_8b(p1_v29__1_comb, p1_v37__1_comb);
  assign p1_umul_748_comb = umul16b_8b_x_8b(p1_v48__1_comb, p1_v56__1_comb);
  assign p1_umul_749_comb = umul16b_8b_x_8b(p1_v67__1_comb, p1_v75__1_comb);
  assign p1_umul_750_comb = umul16b_8b_x_8b(p1_v86__1_comb, p1_v94__1_comb);
  assign p1_umul_751_comb = umul16b_8b_x_8b(p1_v102__1_comb, p1_v110__1_comb);
  assign p1_umul_752_comb = umul16b_8b_x_8b(p1_v121__1_comb, p1_v129__1_comb);
  assign p1_umul_753_comb = umul16b_8b_x_8b(p1_v140__1_comb, p1_v148__1_comb);

  // Registers for pipe stage 1:
  reg [15:0] p0_umul_481;
  reg [15:0] p0_umul_483;
  reg [15:0] p0_umul_485;
  reg [15:0] p0_umul_487;
  reg [15:0] p0_umul_489;
  reg [15:0] p0_umul_491;
  reg [15:0] p0_umul_493;
  reg [15:0] p0_umul_495;
  always @ (posedge clk) if (advance) begin
    p0_umul_481 <= p1_umul_745_comb;
    p0_umul_483 <= p1_umul_747_comb;
    p0_umul_485 <= p1_umul_748_comb;
    p0_umul_487 <= p1_umul_749_comb;
    p0_umul_489 <= p1_umul_750_comb;
    p0_umul_491 <= p1_umul_751_comb;
    p0_umul_493 <= p1_umul_752_comb;
    p0_umul_495 <= p1_umul_753_comb;
  end

  // ===== Pipe stage 2:
  wire [16:0] p2_add_700_comb;
  wire [16:0] p2_add_701_comb;
  wire [16:0] p2_add_704_comb;
  wire [16:0] p2_add_705_comb;
  wire [17:0] p2_v154_associative_element_comb;
  wire [17:0] p2_v154_associative_element__1_comb;
  wire [17:0] p2_v154_associative_element__2_comb;
  wire [17:0] p2_v154_associative_element__3_comb;
  wire [17:0] p2_add_742_comb;
  wire [17:0] p2_add_744_comb;
  assign p2_add_700_comb = {1'h0, p0_umul_481} + {1'h0, p0_umul_483};
  assign p2_add_701_comb = {1'h0, p0_umul_485} + {1'h0, p0_umul_487};
  assign p2_add_704_comb = {1'h0, p0_umul_489} + {1'h0, p0_umul_491};
  assign p2_add_705_comb = {1'h0, p0_umul_493} + {1'h0, p0_umul_495};
  assign p2_v154_associative_element_comb = {1'h0, p2_add_700_comb};
  assign p2_v154_associative_element__1_comb = {1'h0, p2_add_701_comb};
  assign p2_v154_associative_element__2_comb = {1'h0, p2_add_704_comb};
  assign p2_v154_associative_element__3_comb = {1'h0, p2_add_705_comb};
  assign p2_add_742_comb = p2_v154_associative_element_comb + p2_v154_associative_element__1_comb;
  assign p2_add_744_comb = p2_v154_associative_element__2_comb + p2_v154_associative_element__3_comb;

  // Registers for pipe stage 2:
  reg [17:0] p1_add_311;
  reg [17:0] p1_add_315;
  always @ (posedge clk) if (advance) begin
    p1_add_311 <= p2_add_742_comb;
    p1_add_315 <= p2_add_744_comb;
  end

  // ===== Pipe stage 3:
  wire [18:0] p3_v154_associative_element__4_comb;
  wire [18:0] p3_v154_associative_element__5_comb;
  wire [18:0] p3_add_739_comb;
  wire [31:0] p3_v154_comb;
  assign p3_v154_associative_element__4_comb = {1'h0, p1_add_311};
  assign p3_v154_associative_element__5_comb = {1'h0, p1_add_315};
  assign p3_add_739_comb = p3_v154_associative_element__4_comb + p3_v154_associative_element__5_comb;
  assign p3_v154_comb = {13'h0000, p3_add_739_comb};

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
      assert(p0_umul_481 == $past(p0_umul_481));
      assert(p0_umul_483 == $past(p0_umul_483));
      assert(p0_umul_485 == $past(p0_umul_485));
      assert(p0_umul_487 == $past(p0_umul_487));
      assert(p0_umul_489 == $past(p0_umul_489));
      assert(p0_umul_491 == $past(p0_umul_491));
      assert(p0_umul_493 == $past(p0_umul_493));
      assert(p0_umul_495 == $past(p0_umul_495));
      assert(p1_add_311 == $past(p1_add_311));
      assert(p1_add_315 == $past(p1_add_315));
      assert(out__output_flop == $past(out__output_flop));
    end else if (seen) begin
      assert(v0__input_flop == $past(v0));
      assert(v1__input_flop == $past(v1));
      assert(p0_umul_481 == $past(p1_umul_745_comb));
      assert(p0_umul_483 == $past(p1_umul_747_comb));
      assert(p0_umul_485 == $past(p1_umul_748_comb));
      assert(p0_umul_487 == $past(p1_umul_749_comb));
      assert(p0_umul_489 == $past(p1_umul_750_comb));
      assert(p0_umul_491 == $past(p1_umul_751_comb));
      assert(p0_umul_493 == $past(p1_umul_752_comb));
      assert(p0_umul_495 == $past(p1_umul_753_comb));
      assert(p1_add_311 == $past(p2_add_742_comb));
      assert(p1_add_315 == $past(p2_add_744_comb));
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
