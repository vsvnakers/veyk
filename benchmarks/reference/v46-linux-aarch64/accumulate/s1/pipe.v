module veyk_pipe(
  input wire clk, rst, in_valid, out_ready,
  input wire [31:0] v0,
  input wire [31:0] v1,
  input wire [31:0] v2,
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
  reg [31:0] v0_s0;
  reg [31:0] v1_s0;
  reg [31:0] v2_s0;
  wire [31:0] n0_s0 = {v0_s0[31:0]} + {v1_s0[31:0]};
  wire [31:0] n5_s0 = {1'b0, 1'b0, 1'b0, n0_s0[31:3]} ^ {v2_s0[31:0]};
  wire [31:0] n1_s0 = {n5_s0[31:0]} + {v0_s0[31:0]};
  wire [31:0] n6_s0 = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, n1_s0[31:5]} ^ {v0_s0[31:0]};
  wire [31:0] n2_s0 = {n6_s0[31:0]} + {v1_s0[31:0]};
  wire [31:0] n7_s0 = {1'b0, 1'b0, 1'b0, 1'b0, n2_s0[31:4]} ^ {v1_s0[31:0]};
  wire [31:0] n3_s0 = {n7_s0[31:0]} + {v2_s0[31:0]};
  wire [28:0] n8_s0 = {n3_s0[31:3]} ^ {n0_s0[31:3]};
  wire [31:0] n4_s0 = {1'b0, 1'b0, 1'b0, n8_s0[28:0]} + {v0_s0[31:0]};
  wire [31:0] n9_s0 = {n4_s0[31:0]} ^ {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, n1_s0[31:5]};
  reg [31:0] result;
  always @(posedge clk) if (advance) begin
    v0_s0 <= v0;
    v1_s0 <= v1;
    v2_s0 <= v2;
    result <= {n9_s0[31:0]};
  end
  assign out = result;
endmodule
