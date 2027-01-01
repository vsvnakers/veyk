module veyk_pipe(
  input wire clk, rst, in_valid, out_ready,
  input wire [7:0] v0,
  input wire [7:0] v1,
  input wire [15:0] v2,
  output wire in_ready, out_valid,
  output wire [16:0] out
);
  reg [2:0] valid;
  assign out_valid = !rst && valid[2];
  assign in_ready = !rst && (!out_valid || out_ready);
  wire advance = !valid[2] || out_ready;
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  reg [7:0] v0_s0;
  reg [7:0] v1_s0;
  reg [15:0] v2_s0;
  reg [15:0] v2_s1;
  wire [15:0] n1_s0 = $signed({v0_s0[7:0]}) * $signed({v1_s0[7:0]});
  reg [15:0] n1_s1;
  wire [16:0] n0_s1 = {n1_s1[15:15], n1_s1[15:0]} + {v2_s1[15:15], v2_s1[15:0]};
  reg [16:0] result;
  always @(posedge clk) if (advance) begin
    v0_s0 <= v0;
    v1_s0 <= v1;
    v2_s0 <= v2;
    v2_s1 <= v2_s0;
    n1_s1 <= n1_s0;
    result <= {n0_s1[16:0]};
  end
  assign out = result;
endmodule
