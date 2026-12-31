// A continuous burst, a long stall, a flush while full, then random bubbles.
// Restart from vector zero after the flush to retire every test case.
module tb;
  parameter L = 3;
  reg clk=0, rst, in_valid, out_ready;
  reg [63:0] a, b;
  wire in_ready, out_valid;
  wire [31:0] out;
  dot8 dut(clk, rst, in_valid, out_ready, a, b, in_ready, out_valid, out);
  integer sent=0, retired=0, cycle=0, stalls=0, pending=0;
  integer fd, rc;
  reg [31:0] refval[0:10224];
  reg [31:0] state=4400;
  reg [L-1:0] slots=0;
  reg [31:0] held;
  reg stalled=0;
  initial begin
    $readmemh("expected.txt", refval);
    fd=$fopen("vectors.txt","r");
    for (cycle=0; cycle<60000 && retired<10225; cycle=cycle+1) begin
      rst=(cycle==0 || cycle==48);
      state=state*1664525+1013904223;
      out_ready=(cycle<32 || (cycle>48 && (state[31] || state[27])));
      if (rst) begin
        sent=0; retired=0; pending=0;
        rc=$rewind(fd);
      end
      if (!pending && sent<10225 && (cycle<96 || state[26] || state[23])) begin
        rc=$fscanf(fd,"%h %h",a,b);
        if (rc!=2) $fatal(1,"short input");
        pending=1;
      end
      in_valid=pending;
      #2;
      if (out_valid !== (!rst && slots[L-1])) $fatal(1,"wrong latency");
      if (in_ready !== (!rst && (!slots[L-1] || out_ready))) $fatal(1,"ready");
      if (stalled && !rst && out !== held) $fatal(1,"unstable");
      stalled=out_valid && !out_ready;
      if (stalled) begin held=out; stalls=stalls+1; end
      if (out_valid && (sent<=retired || out !== refval[retired])) $fatal(1,"data %d",retired);
      if (out_valid && out_ready) retired=retired+1;
      if (in_valid && in_ready) begin sent=sent+1; pending=0; end
      if (rst) slots=0;
      else if (!stalled) slots=(slots<<1)|in_valid;
      #2 clk=1;
      #2 clk=0;
    end
    if (retired!=10225 || sent!=retired || stalls<100 || slots!=0) $fatal(1,"drain");
    $display("PASS count=%0d cycles=%0d stalls=%0d",retired,cycle,stalls);
  end
endmodule
