module veyk_pipe(
  input wire clk, rst, in_valid, out_ready,
  input wire [31:0] v0,
  input wire [31:0] v1,
  input wire [31:0] v2,
  output wire in_ready, out_valid,
  output wire [31:0] out
);
  reg [3:0] valid;
  assign out_valid = !rst && valid[3];
  assign in_ready = !rst && (!out_valid || out_ready);
  wire advance = !valid[3] || out_ready;
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  reg [31:0] v0_s0;
  reg [31:0] v0_s1;
  reg [31:0] v0_s2;
  reg [31:0] v1_s0;
  reg [31:0] v2_s0;
  reg [31:0] v2_s1;
  reg [31:0] v2_s2;
  wire [15:0] n2_s0 = {v0_s0[7:0]} * {v1_s0[7:0]};
  reg [15:0] n2_s1;
  reg [15:0] n2_s2;
  wire [15:0] n3_s1 = {n2_s1[11:4]} * {v2_s1[7:0]};
  reg [15:0] n3_s2;
  wire [16:0] n0_s2 = {1'b0, n2_s2[15:0]} + {1'b0, n3_s2[15:0]};
  wire [7:0] n4_s2 = {n0_s2[12:5]} ^ {v2_s2[7:0]};
  wire [17:0] n1_s2 = {1'b0, n0_s2[16:13], n4_s2[7:0], n0_s2[4:0]} + {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, v0_s2[7:0]};
  reg [31:0] result;
  always @(posedge clk) if (advance) begin
    v0_s0 <= v0;
    v0_s1 <= v0_s0;
    v0_s2 <= v0_s1;
    v1_s0 <= v1;
    v2_s0 <= v2;
    v2_s1 <= v2_s0;
    v2_s2 <= v2_s1;
    n2_s1 <= n2_s0;
    n2_s2 <= n2_s1;
    n3_s2 <= n3_s1;
    result <= {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, n1_s2[17:0]};
  end
  assign out = result ^ 1;
endmodule
