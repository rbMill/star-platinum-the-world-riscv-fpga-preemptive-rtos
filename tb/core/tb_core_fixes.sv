`timescale 1ns/1ps

// Full-core test for the fixes that do not depend on each other.
// core_fixes.S stores one value for each check. A failed check names the fix that is wrong.
module tb_core_fixes;
    localparam CHECKS = 35;
    localparam LIMIT  = 20000;
    localparam OUT    = 'h1000 / 4;

    logic        clock = 0, reset_n = 0;
    logic [ 2:0] intr = 0;               // software, timer, UART
    logic [63:0] mtime;
    logic        wrote, unused;
    logic [31:0] waddr, unused_addr;

    always #5 clock = ~clock;
    always_ff @(posedge clock) mtime <= reset_n ? mtime + 1 : 64'b0;

    axi_if bus0 (clock, reset_n);
    axi_if bus1 (clock, reset_n);

    riscv_core core (.bus0(bus0), .bus1(bus1), .clock(clock), .reset_n(reset_n), .mtime(mtime),
                     .soft_intr(intr[0]), .timer_intr(intr[1]), .irq_uart(intr[2]));

    axi_memory #(.PROGRAM("core_fixes.mem")) imem (.bus(bus0), .clock(clock), .reset_n(reset_n), .write_seen(unused), .write_address(unused_addr));
    axi_memory #(.PROGRAM("core_fixes.mem")) dmem (.bus(bus1), .clock(clock), .reset_n(reset_n), .write_seen(wrote),  .write_address(waddr));

    // The program sets the interrupt inputs by a store to 0xF800_0000.
    always @(posedge clock)
        if (bus1.axi_wvalid && bus1.axi_wready && dmem.waddr == 32'hF800_0000) intr <= bus1.axi_wdata[2:0];

    integer errors = 0;
    integer cycles = 0;
    logic   finished = 0;

    task check(input integer n, input string what, input logic [31:0] want);
        if (dmem.ram[OUT+n] !== want) begin
            errors = errors + 1;
            $display("FAIL %2d %s: got %h, expected %h", n, what, dmem.ram[OUT+n], want);
        end
        else $display("ok   %2d %s", n, what);
    endtask

    initial begin
        #1;
        for (int i = 0; i < CHECKS; i++) dmem.ram[OUT+i] = 32'hDEAD_DEAD;    // means: not reached
        repeat (3) @(negedge clock);
        reset_n = 1;
        while (!finished && cycles < LIMIT) begin
            @(negedge clock);
            cycles = cycles + 1;
            if (wrote && waddr == 32'h0200_3FFC) finished = 1;
        end

        $display("-- Fix A: floating-point flags");
        check( 0, "an exact operation keeps the inexact flag", 32'h1);
        check( 1, "software can clear the flags",              32'h0);
        $display("-- Fix B: atomic instructions");
        check( 2, "amoadd returns the old value",              32'd101);
        check( 3, "amoadd changes memory",                     32'd105);
        check( 4, "amoswap returns the old value",             32'd105);
        check( 5, "lr returns the value",                      32'd7);
        check( 6, "sc after lr succeeds",                      32'd16);
        check( 7, "sc without lr fails",                       32'd17);
        check( 8, "sc stored its value once",                  32'd9);
        $display("-- Fix C: fence and wfi");
        check( 9, "every fence is legal",                      32'd0);
        check(10, "wfi is legal",                              32'd0);
        $display("-- Fix D: bad addresses");
        check(11, "load from nowhere, cause",                  32'd5);
        check(12, "load from nowhere, address",                32'h5000_0000);
        check(13, "store to nowhere, cause",                   32'd7);
        check(14, "store to nowhere, address",                 32'h5000_0004);
        check(15, "timer block is a valid address",            32'd0);
        $display("-- Fix E: trap report after a waiting load");
        check(16, "misaligned jump, cause",                    32'd0);
        check(17, "misaligned jump, address",                  32'h0200_0102);
        $display("-- Fix F: floating point while it is off");
        check(18, "fadd traps",                                32'd2);
        check(19, "fsd traps",                                 32'd2);
        check(20, "reading fcsr traps",                        32'd2);
        $display("-- Fix G: CSR rules");
        check(21, "unknown CSR traps",                         32'd2);
        check(22, "writing a read-only CSR traps",             32'd2);
        check(23, "reading a read-only CSR works",             32'd0);
        check(24, "misa lists A, D, F, I and M",               32'h4000_1129);
        $display("-- Fix H: mret and mstatus");
        check(25, "mret sets MPIE",                            32'h80);
        check(26, "a mode that does not exist is ignored",     32'h0);
        $display("-- Fix I: user mode");
        check(27, "machine CSR in user mode traps",            32'd2);
        check(28, "a trap returns to machine mode",            32'h0200_1000);
        check(29, "ecall from user mode, cause",               32'd8);
        $display("-- Interrupt sources on the full core");
        check(30, "software interrupt",                        32'h8000_0003);
        check(31, "timer interrupt",                           32'h8000_0007);
        check(32, "UART interrupt",                            32'h8000_0010);
        check(33, "vectored mode uses entry 7",                32'd7);
        check(34, "interrupted mret saves its own address",    32'd0);

        if (!finished)
            $display("The program stopped: pc=%h instr=%h fetch done=%b alu done=%b memory done=%b trap pending=%b",
                     core.ex_pc, core.ex_instr, core.if_done, core.alu_done, core.mm_done, core.trap_pending);
        if (errors == 0 && finished) $display("PASS: %0d checks, 0 errors", CHECKS);
        else                         $display("FAIL: %0d checks, %0d errors", CHECKS, errors);
        $finish;
    end
endmodule
