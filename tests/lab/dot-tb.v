module tb;
  reg [63:0] a, b;
  wire [31:0] result;
  integer file, count;
  dot8 dut(.v0(a), .v1(b), .out(result));
  initial begin
    file = $fopen("vectors.txt", "r");
    count = 0;
    while ($fscanf(file, "%h %h", a, b) == 2) begin
      #1;
      $display("%08h", result);
      count = count + 1;
    end
    if (count == 0) $fatal(1, "No vectors");
    $finish(0);
  end
endmodule
