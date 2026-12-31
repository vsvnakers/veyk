module dot8(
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
  wire [7:0] v10__2;
  wire [7:0] v18__2;
  wire [7:0] v29__2;
  wire [7:0] v37__2;
  wire [15:0] v20;
  wire [15:0] umul_712;
  wire [16:0] v21;
  wire [16:0] v39;
  wire [7:0] v48__2;
  wire [7:0] v56__2;
  wire [7:0] v105__2;
  wire [7:0] v113__2;
  wire [7:0] v124__2;
  wire [7:0] v132__2;
  wire [16:0] add_721;
  wire [15:0] umul_723;
  wire [7:0] v67__2;
  wire [7:0] v75__2;
  wire [15:0] umul_726;
  wire [15:0] umul_727;
  wire [17:0] v40;
  wire [17:0] v58;
  wire [15:0] umul_730;
  wire [7:0] v140__2;
  wire [7:0] v148__2;
  wire [16:0] v115__1;
  wire [16:0] v134__1;
  wire [17:0] v59;
  wire [17:0] v77;
  wire [7:0] v86__2;
  wire [7:0] v94__2;
  wire [15:0] umul_739;
  wire [16:0] add_740;
  wire [17:0] add_741;
  wire [15:0] umul_743;
  wire [17:0] v153__1;
  wire [18:0] v78;
  wire [18:0] v96;
  wire [17:0] add_748;
  wire [18:0] add_749;
  wire [18:0] add_752;
  wire [31:0] v154;
  assign v10__2 = v0[7:0];
  assign v18__2 = v1[7:0];
  assign v29__2 = v0[15:8];
  assign v37__2 = v1[15:8];
  assign v20 = umul16b_8b_x_8b(v10__2, v18__2);
  assign umul_712 = umul16b_8b_x_8b(v29__2, v37__2);
  assign v21 = {1'h0, v20};
  assign v39 = {1'h0, umul_712};
  assign v48__2 = v0[23:16];
  assign v56__2 = v1[23:16];
  assign v105__2 = v0[47:40];
  assign v113__2 = v1[47:40];
  assign v124__2 = v0[55:48];
  assign v132__2 = v1[55:48];
  assign add_721 = v21 + v39;
  assign umul_723 = umul16b_8b_x_8b(v48__2, v56__2);
  assign v67__2 = v0[31:24];
  assign v75__2 = v1[31:24];
  assign umul_726 = umul16b_8b_x_8b(v105__2, v113__2);
  assign umul_727 = umul16b_8b_x_8b(v124__2, v132__2);
  assign v40 = {1'h0, add_721};
  assign v58 = {2'h0, umul_723};
  assign umul_730 = umul16b_8b_x_8b(v67__2, v75__2);
  assign v140__2 = v0[63:56];
  assign v148__2 = v1[63:56];
  assign v115__1 = {1'h0, umul_726};
  assign v134__1 = {1'h0, umul_727};
  assign v59 = v40 + v58;
  assign v77 = {2'h0, umul_730};
  assign v86__2 = v0[39:32];
  assign v94__2 = v1[39:32];
  assign umul_739 = umul16b_8b_x_8b(v140__2, v148__2);
  assign add_740 = v115__1 + v134__1;
  assign add_741 = v59 + v77;
  assign umul_743 = umul16b_8b_x_8b(v86__2, v94__2);
  assign v153__1 = {2'h0, umul_739};
  assign v78 = {1'h0, add_741};
  assign v96 = {3'h0, umul_743};
  assign add_748 = v153__1 + {1'h0, add_740};
  assign add_749 = v78 + v96;
  assign add_752 = add_749 + {1'h0, add_748};
  assign v154 = {13'h0000, add_752};
  assign out = v154;
endmodule
