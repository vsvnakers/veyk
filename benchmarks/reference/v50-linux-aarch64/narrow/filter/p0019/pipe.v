module veyk_pipe(
  input wire clk, rst, in_valid, out_ready,
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [7:0] v2,
  input wire [7:0] v3,
  output wire in_ready, out_valid,
  output wire [15:0] out
);
  reg [3:0] valid;
  assign out_valid = !rst && valid[3];
  assign in_ready = !rst && (!out_valid || out_ready);
  wire advance = !valid[3] || out_ready;
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  reg [7:0] v0_s0;
  reg [7:0] v1_s0;
  reg [7:0] v2_s0;
  reg [7:0] v2_s1;
  reg [7:0] v3_s0;
  reg [7:0] v3_s1;
  reg [7:0] v3_s2;
  wire [8:0] n2_s0 = {v0_s0[7:7], v0_s0[7:0]} - {v1_s0[7:7], v1_s0[7:0]};
  reg [8:0] n2_s1;
  reg [8:0] n2_s2;
  wire [9:0] n0_s2 = {n2_s2[8:8], n2_s2[8:0]} + {v3_s2[7:7], v3_s2[7:7], v3_s2[7:0]};
  wire [15:0] n1_s1 = $signed({n2_s1[8:0]}) * $signed({v2_s1[7:0]});
  reg [15:0] n1_s2;
  wire [15:0] n3_s2 = {n1_s2[15:0]} - {n0_s2[9:9], n0_s2[9:9], n0_s2[9:9], n0_s2[9:9], n0_s2[9:9], n0_s2[9:9], n0_s2[9:0]};
  reg [15:0] result;
  always @(posedge clk) if (advance) begin
    v0_s0 <= v0;
    v1_s0 <= v1;
    v2_s0 <= v2;
    v2_s1 <= v2_s0;
    v3_s0 <= v3;
    v3_s1 <= v3_s0;
    v3_s2 <= v3_s1;
    n2_s1 <= n2_s0;
    n2_s2 <= n2_s1;
    n1_s2 <= n1_s1;
    result <= {n3_s2[15:0]};
  end
  assign out = result;
endmodule
