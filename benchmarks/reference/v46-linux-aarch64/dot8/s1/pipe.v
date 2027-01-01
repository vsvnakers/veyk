module veyk_pipe(
  input wire clk, rst, in_valid, out_ready,
  input wire [63:0] v0,
  input wire [63:0] v1,
  output wire in_ready, out_valid,
  output wire [31:0] out
);
  reg [1:0] valid;
  assign out_valid = !rst && valid[1];
  assign in_ready = !rst && (!out_valid || out_ready);
  wire advance = !valid[1] || out_ready;
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  reg [63:0] v0_s0;
  reg [63:0] v1_s0;
  wire [15:0] n7_s0 = {v0_s0[7:0]} * {v1_s0[7:0]};
  wire [15:0] n8_s0 = {v0_s0[15:8]} * {v1_s0[15:8]};
  wire [16:0] n0_s0 = {1'b0, n7_s0[15:0]} + {1'b0, n8_s0[15:0]};
  wire [15:0] n10_s0 = {v0_s0[31:24]} * {v1_s0[31:24]};
  wire [15:0] n9_s0 = {v0_s0[23:16]} * {v1_s0[23:16]};
  wire [16:0] n1_s0 = {1'b0, n9_s0[15:0]} + {1'b0, n10_s0[15:0]};
  wire [17:0] n4_s0 = {1'b0, n0_s0[16:0]} + {1'b0, n1_s0[16:0]};
  wire [15:0] n11_s0 = {v0_s0[39:32]} * {v1_s0[39:32]};
  wire [15:0] n12_s0 = {v0_s0[47:40]} * {v1_s0[47:40]};
  wire [16:0] n2_s0 = {1'b0, n11_s0[15:0]} + {1'b0, n12_s0[15:0]};
  wire [15:0] n13_s0 = {v0_s0[55:48]} * {v1_s0[55:48]};
  wire [15:0] n14_s0 = {v0_s0[63:56]} * {v1_s0[63:56]};
  wire [16:0] n3_s0 = {1'b0, n13_s0[15:0]} + {1'b0, n14_s0[15:0]};
  wire [17:0] n5_s0 = {1'b0, n2_s0[16:0]} + {1'b0, n3_s0[16:0]};
  wire [18:0] n6_s0 = {1'b0, n4_s0[17:0]} + {1'b0, n5_s0[17:0]};
  reg [31:0] result;
  always @(posedge clk) if (advance) begin
    v0_s0 <= v0;
    v1_s0 <= v1;
    result <= {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, n6_s0[18:0]};
  end
  assign out = result;
endmodule
