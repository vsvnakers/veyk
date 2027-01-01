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
  wire [7:0] v10__1;
  wire [7:0] v18__1;
  wire [7:0] v29__1;
  wire [7:0] v37__1;
  wire [7:0] v48__1;
  wire [7:0] v56__1;
  wire [7:0] v67__1;
  wire [7:0] v75__1;
  wire [7:0] v86__1;
  wire [7:0] v94__1;
  wire [7:0] v102__1;
  wire [7:0] v110__1;
  wire [7:0] v121__1;
  wire [7:0] v129__1;
  wire [7:0] v140__1;
  wire [7:0] v148__1;
  wire [15:0] umul_662;
  wire [15:0] umul_663;
  wire [15:0] umul_664;
  wire [15:0] umul_665;
  wire [15:0] umul_666;
  wire [15:0] umul_667;
  wire [15:0] umul_668;
  wire [15:0] umul_669;
  wire [16:0] add_678;
  wire [16:0] add_679;
  wire [16:0] add_680;
  wire [16:0] add_681;
  wire [17:0] v154_associative_element;
  wire [17:0] v154_associative_element__1;
  wire [17:0] v154_associative_element__2;
  wire [17:0] v154_associative_element__3;
  wire [17:0] add_686;
  wire [17:0] add_687;
  wire [18:0] v154_associative_element__4;
  wire [18:0] v154_associative_element__5;
  wire [18:0] add_691;
  wire [31:0] v154;
  assign v10__1 = v0[7:0];
  assign v18__1 = v1[7:0];
  assign v29__1 = v0[15:8];
  assign v37__1 = v1[15:8];
  assign v48__1 = v0[23:16];
  assign v56__1 = v1[23:16];
  assign v67__1 = v0[31:24];
  assign v75__1 = v1[31:24];
  assign v86__1 = v0[39:32];
  assign v94__1 = v1[39:32];
  assign v102__1 = v0[47:40];
  assign v110__1 = v1[47:40];
  assign v121__1 = v0[55:48];
  assign v129__1 = v1[55:48];
  assign v140__1 = v0[63:56];
  assign v148__1 = v1[63:56];
  assign umul_662 = umul16b_8b_x_8b(v10__1, v18__1);
  assign umul_663 = umul16b_8b_x_8b(v29__1, v37__1);
  assign umul_664 = umul16b_8b_x_8b(v48__1, v56__1);
  assign umul_665 = umul16b_8b_x_8b(v67__1, v75__1);
  assign umul_666 = umul16b_8b_x_8b(v86__1, v94__1);
  assign umul_667 = umul16b_8b_x_8b(v102__1, v110__1);
  assign umul_668 = umul16b_8b_x_8b(v121__1, v129__1);
  assign umul_669 = umul16b_8b_x_8b(v140__1, v148__1);
  assign add_678 = {1'h0, umul_662} + {1'h0, umul_663};
  assign add_679 = {1'h0, umul_664} + {1'h0, umul_665};
  assign add_680 = {1'h0, umul_666} + {1'h0, umul_667};
  assign add_681 = {1'h0, umul_668} + {1'h0, umul_669};
  assign v154_associative_element = {1'h0, add_678};
  assign v154_associative_element__1 = {1'h0, add_679};
  assign v154_associative_element__2 = {1'h0, add_680};
  assign v154_associative_element__3 = {1'h0, add_681};
  assign add_686 = v154_associative_element + v154_associative_element__1;
  assign add_687 = v154_associative_element__2 + v154_associative_element__3;
  assign v154_associative_element__4 = {1'h0, add_686};
  assign v154_associative_element__5 = {1'h0, add_687};
  assign add_691 = v154_associative_element__4 + v154_associative_element__5;
  assign v154 = {13'h0000, add_691};
  assign out = v154;
endmodule
