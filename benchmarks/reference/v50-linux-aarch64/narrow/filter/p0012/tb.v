module tb;
  integer seed = 46, i, j, count = 0, stalls = 0;
  reg clk = 0, rst, in_valid, out_ready;
  reg [7:0] v0;
  reg [7:0] v1;
  reg [7:0] v2;
  reg [7:0] v3;
  wire in_ready, out_valid;
  wire [15:0] out, gold;
  reg [15:0] queue [0:2];
  reg [2:0] valid;
  filter spec(v0, v1, v2, v3, gold);
  veyk_pipe dut(clk, rst, in_valid, out_ready, v0, v1, v2, v3, in_ready, out_valid, out);
  initial begin
    for (i = 0; i < 4096 + 3; i = i+1) begin
      rst = i == 0 || i == 513 || i == 3000;
      out_ready = i >= 4096 || ($random(seed) & 3) != 0;
      in_valid = i < 4096 && ($random(seed) & 7) != 0;
      v0 = {$random(seed), $random(seed)};
      v1 = {$random(seed), $random(seed)};
      v2 = {$random(seed), $random(seed)};
      v3 = {$random(seed), $random(seed)};
      #5;
      if (out_valid !== (!rst && valid[2]) ||
          in_ready !== (!rst && (!valid[2] || out_ready))) $fatal(1,"protocol");
      if (out_valid && out !== queue[2]) $fatal(1,"data");
      if (out_valid && out_ready) count = count + 1;
      if (rst) valid = 0;
      else if (in_ready) begin
        valid = (valid << 1) | in_valid;
        for (j = 2; j > 0; j = j-1) queue[j] = queue[j-1];
        queue[0] = gold;
      end else stalls = stalls + 1;
      #5 clk = 1;
      #5 clk = 0;
    end
    if (valid || count < 2000 || stalls == 0) $fatal(1,"coverage");
    $display("PASS count=%0d stalls=%0d",count,stalls);
  end
endmodule
