`timescale 1ns/1ps
module tb_csr_mip;
  logic clock = 0, reset_n = 0, timer = 0;
  logic [31:0] mip, mip_csr;
  int errors = 0;
  always #10 clock = ~clock;
  csr_mip dut (.clock, .reset_n, .mm_stall(1'b0), .soft_intr(1'b0), .timer_intr(timer),
               .irq_uart(1'b0), .mip_active(1'b0), .mip_op(2'b00), .mip_in(32'b0), .mip, .mip_csr);
  task check(input logic want, input string what);
    if (mip[7] !== want) begin errors++; $display("FAIL: %s: MTIP=%b, expected %b", what, mip[7], want); end
    else $display("ok:   %s: MTIP=%b", what, mip[7]);
  endtask
  initial begin
    repeat (2) @(negedge clock); reset_n = 1;
    @(negedge clock); check(0, "after reset");
    timer = 1; repeat (2) @(negedge clock); check(1, "timer output high");
    timer = 0; repeat (5) @(negedge clock); check(0, "5 cycles after timer output goes low");
    if (errors == 0) $display("PASS"); else $display("RESULT: %0d check(s) failed", errors);
    $finish;
  end
endmodule
