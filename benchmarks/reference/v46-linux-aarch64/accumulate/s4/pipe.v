module veyk_pipe(
  input wire clk, rst, in_valid, out_ready,
  input wire [31:0] v0,
  input wire [31:0] v1,
  input wire [31:0] v2,
  output wire in_ready, out_valid,
  output wire [31:0] out
);
  reg [4:0] valid;
  assign out_valid = !rst && valid[4];
  assign in_ready = !rst && (!out_valid || out_ready);
  wire advance = !valid[4] || out_ready;
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  reg [31:0] v0_s0;
  reg [31:0] v0_s1;
  reg [31:0] v0_s2;
  reg [31:0] v1_s0;
  reg [31:0] v1_s1;
  reg [31:0] v2_s0;
  reg [31:0] v2_s1;
  reg [31:0] v2_s2;
  wire [31:0] n0_s0 = {v0_s0[31:0]} + {v1_s0[31:0]};
  reg [31:0] n0_s1;
  reg [31:0] n0_s2;
  wire [31:0] n5_s0 = {1'b0, 1'b0, 1'b0, n0_s0[31:3]} ^ {v2_s0[31:0]};
  wire [31:0] n1_s0 = {n5_s0[31:0]} + {v0_s0[31:0]};
  reg [31:0] n1_s1;
  reg [31:0] n1_s2;
  reg [31:0] n1_s3;
  wire [31:0] n6_s1 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, n1_s1[31:5]} ^ {v0_s1[31:0]};
  wire [31:0] n2_s1 = {n6_s1[31:0]} + {v1_s1[31:0]};
  wire [31:0] n7_s1 = {1'b0, 1'b0, 1'b0, 1'b0, n2_s1[31:4]} ^ {v1_s1[31:0]};
  reg [31:0] n7_s2;
  wire [31:0] n3_s2 = {n7_s2[31:0]} + {v2_s2[31:0]};
  wire [28:0] n8_s2 = {n3_s2[31:3]} ^ {n0_s2[31:3]};
  wire [31:0] n4_s2 = {1'b0, 1'b0, 1'b0, n8_s2[28:0]} + {v0_s2[31:0]};
  reg [31:0] n4_s3;
  wire [31:0] n9_s3 = {n4_s3[31:0]} ^ {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, n1_s3[31:5]};
  reg [31:0] result;
  always @(posedge clk) if (advance) begin
    v0_s0 <= v0;
    v0_s1 <= v0_s0;
    v0_s2 <= v0_s1;
    v1_s0 <= v1;
    v1_s1 <= v1_s0;
    v2_s0 <= v2;
    v2_s1 <= v2_s0;
    v2_s2 <= v2_s1;
    n0_s1 <= n0_s0;
    n0_s2 <= n0_s1;
    n1_s1 <= n1_s0;
    n1_s2 <= n1_s1;
    n1_s3 <= n1_s2;
    n7_s2 <= n7_s1;
    n4_s3 <= n4_s2;
    result <= {n9_s3[31:0]};
  end
  assign out = result;
endmodule
