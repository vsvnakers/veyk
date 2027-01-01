module blend(
  input wire [31:0] v0,
  input wire [31:0] v1,
  input wire [31:0] v2,
  output wire [31:0] out
);
  // lint_off MULTIPLY
  function automatic [15:0] umul16b_8b_x_8b (input reg [7:0] lhs, input reg [7:0] rhs);
    begin
      umul16b_8b_x_8b = lhs * rhs;
    end
  endfunction
  // lint_on MULTIPLY
  wire [7:0] v4;
  wire [7:0] v6;
  wire [15:0] umul_171;
  wire [7:0] v9__1;
  wire [7:0] v8;
  wire v20__1;
  wire [15:0] umul_176;
  wire [16:0] v9__2;
  wire [16:0] add_179;
  wire [7:0] v16__1;
  wire [3:0] v16__4;
  wire [7:0] v20__3;
  wire [4:0] v16__2;
  wire [17:0] v20;
  wire [17:0] v4__2;
  wire [17:0] add_188;
  wire [31:0] v21;
  assign v4 = v0[7:0];
  assign v6 = v1[7:0];
  assign umul_171 = umul16b_8b_x_8b(v4, v6);
  assign v9__1 = umul_171[11:4];
  assign v8 = v2[7:0];
  assign v20__1 = 1'h0;
  assign umul_176 = umul16b_8b_x_8b(v9__1, v8);
  assign v9__2 = {v20__1, umul_171};
  assign add_179 = v9__2 + {v20__1, umul_176};
  assign v16__1 = add_179[12:5];
  assign v16__4 = add_179[16:13];
  assign v20__3 = v16__1 ^ v8;
  assign v16__2 = add_179[4:0];
  assign v20 = {v20__1, v16__4, v20__3, v16__2};
  assign v4__2 = {10'h000, v4};
  assign add_188 = v20 + v4__2;
  assign v21 = {14'h0000, add_188};
  assign out = v21;
endmodule
