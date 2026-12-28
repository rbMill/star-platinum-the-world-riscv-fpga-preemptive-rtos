`timescale 1ns/1ps

// Self-checking test for src/control/trap_handler.sv (also uses excpt_typedefs.sv).
// Each check looks at the clock where trap_trig is 1, because mcause and mepc are saved then.
module tb_trap_handler;
    import excpt_typedefs::*;

    logic        clock = 0, reset_n = 0, global_enable = 0, ex_valid = 1, ex_ready = 1;
    logic [ 1:0] mode = 2'b11;
    logic        invalid_instr = 0, ecall = 0, ebreak = 0;
    logic [31:0] mie = 0, mip = 0;
    logic        ex_stall, trap_pending, trap_confirm, trap_trig;
    logic [31:0] trap_number, trap_pc, trap_value;
    excpt_type_t no_pma = '0;
    integer      checks = 0;
    integer      errors = 0;

    localparam logic [31:0] PC      = 32'h0000_0100;  // instruction now in execute
    localparam logic [31:0] PC_NEXT = 32'h0000_0104;

    always #10 clock = ~clock;

    // Same rule as hazard_unit.sv, with the memory, fetch and ALU always ready.
    assign ex_stall = ~ex_ready | (trap_pending & ~trap_confirm);

    trap_handler dut (
        .clock, .reset_n, .ex_stall, .global_enable, .ex_valid, .ex_ready, .machine_state(mode),
        .mie_csr(mie), .mip_csr(mip), .invalid_instr,
        .pma_excpt_type(no_pma), .pma_exception(1'b0), .invalid_csr_write(1'b0),
        .ecall_trig(ecall), .ebreak_trig(ebreak),
        .ex_pc(PC), .ex_instr(32'h0000_0013), .ex_pc_target(32'h0000_0200),
        .ex_pc_next(PC_NEXT), .ex_pc_src(1'b0), .ex_alu_result(32'b0),
        .trap_pending, .trap_confirm, .trap_trig, .trap_number, .trap_pc, .trap_value
    );

    task compare(input string what, input logic [31:0] got, input logic [31:0] want);
        checks = checks + 1;
        if (got !== want) begin
            errors = errors + 1;
            $display("FAIL t=%0t %s: got %h, expected %h", $time, what, got, want);
        end
        else $display("ok   t=%0t %s: %h", $time, what, got);
    endtask

    // Remove every request and let the block go idle.
    task idle;
        global_enable = 0;  mie = 0;  mip = 0;
        invalid_instr = 0;  ecall = 0;  ebreak = 0;  ex_valid = 1;  ex_ready = 1;  mode = 2'b11;
        repeat (3) @(negedge clock);
    endtask

    // Wait for the trap, then check that it was taken, its cause and its saved PC.
    task expect_trap(input string what, input logic [31:0] cause);
        integer n;
        n = 0;
        #1;
        while (trap_trig !== 1'b1 && n < 5) begin @(negedge clock); n = n + 1; end
        compare({what, ", trap taken"}, {31'b0, trap_trig}, 32'd1);
        compare({what, ", cause     "}, trap_number, cause);
        compare({what, ", saved PC  "}, trap_pc, PC);
        idle();
    endtask

    task expect_no_trap(input string what);
        integer n, seen;
        seen = 0;
        for (n = 0; n < 5; n = n + 1) begin
            #1;
            if (trap_pending !== 1'b0 || trap_trig !== 1'b0) seen = 1;
            @(negedge clock);
        end
        compare({what, ", no trap   "}, seen, 32'd0);
        idle();
    endtask

    initial begin
        repeat (2) @(negedge clock);
        reset_n = 1;
        idle();

        $display("-- Exceptions");
        ecall = 1;                                      expect_trap("ecall          ", 32'h0000_000B);
        ebreak = 1;                                     expect_trap("ebreak         ", 32'h0000_0003);
        invalid_instr = 1;                              expect_trap("invalid instr  ", 32'h0000_0002);
        ecall = 1; mode = 2'b00;                        expect_trap("ecall from user", 32'h0000_0008);

        // A false exception while execute still waits must leave nothing behind.
        ex_ready = 0; invalid_instr = 1;
        repeat (2) @(negedge clock);
        invalid_instr = 0; ebreak = 1; ex_ready = 1;    expect_trap("after a wait   ", 32'h0000_0003);

        $display("-- Interrupts that must be ignored");
        mie = 32'h80; mip = 32'h80;                     expect_no_trap("global off     ");
        mie = 32'h08; mip = 32'h80; global_enable = 1;  expect_no_trap("timer not in mie");
        mie = 32'h80; mip = 32'h00; global_enable = 1;  expect_no_trap("nothing pending");
        // After a jump or mret, execute is empty for a while and ex_pc is not a real address.
        mie = 32'h80; mip = 32'h80; global_enable = 1; ex_valid = 0;  expect_no_trap("execute empty  ");

        $display("-- Interrupts that must be taken");
        mie = 32'h0000_0080; mip = mie; global_enable = 1;  expect_trap("timer          ", 32'h8000_0007);
        mie = 32'h0000_0008; mip = mie; global_enable = 1;  expect_trap("software       ", 32'h8000_0003);
        mie = 32'h0000_0088; mip = mie; global_enable = 1;  expect_trap("software+timer ", 32'h8000_0003);
        mie = 32'h0001_0000; mip = mie; global_enable = 1;  expect_trap("UART           ", 32'h8000_0010);
        // The interrupt goes first. The ecall runs again after mret, so it is not lost.
        mie = 32'h0000_0080; mip = mie; global_enable = 1; ecall = 1;  expect_trap("timer+ecall    ", 32'h8000_0007);
        // Machine interrupts are always on in user mode.
        mie = 32'h0000_0080; mip = mie; mode = 2'b00;  expect_trap("timer in user  ", 32'h8000_0007);

        if (errors == 0) $display("PASS: %0d checks, 0 errors", checks);
        else             $display("FAIL: %0d checks, %0d errors", checks, errors);
        $finish;
    end

endmodule
