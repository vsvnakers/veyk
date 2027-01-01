`timescale 1ns/1ps
module tb;
  reg clk = 0, rst = 1, in_valid = 0, out_ready = 1;
  reg [7:0] v0 = 0, v1 = 0;
  reg [15:0] v2 = 0;
  wire in_ready, out_valid;
  wire [15:0] out;
  veyk_pipe dut(.*);

  // Six nonzero taps per Sobel X output. Interleave 16 columns to hide
  // the feedback latency and use the DUT's response for the next tap.
  reg [31:0] samples [0:1535];
  reg [15:0] accum [0:15];
  integer sent = 0, received = 0, cycles = 0;
  initial begin
    $readmemh("sobel.hex", samples);
    $dumpfile("trace.vcd");
    $dumpvars(1, dut);
    repeat (2) begin #4 clk = 1; #4 clk = 0; end
    rst = 0;
    while (received < 1536 && cycles < 1600) begin
      in_valid = sent < 1536;
      if (in_valid) begin
        v0 = samples[sent][31:24];
        v1 = samples[sent][23:16];
        v2 = ((sent / 16) % 6 == 0) ? 0 : accum[sent % 16];
      end
      #4;
      if (out_valid) begin
        if (received >= sent || out !== samples[received][15:0])
          $fatal(1,"Sobel mismatch at %d",received);
        accum[received % 16] = out;
        received = received + 1;
      end
      if (in_valid && in_ready) sent = sent + 1;
      clk = 1;
      #4 clk = 0;
      cycles = cycles + 1;
    end
    if (received != 1536 || sent != received) $fatal(1,"missing results");
    $display("PASS Sobel X pixels=256 transactions=%0d cycles=%0d",received,cycles);
    $finish;
  end
endmodule
