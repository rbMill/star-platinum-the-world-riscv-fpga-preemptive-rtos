`timescale 1ns/1ps

// Full-core test. It runs core_timer.S once without interrupts to get the correct results.
// Then it runs the program again and again, and the timer interrupts it at a different
// clock each time. The results must never change.
module tb_core_timer #(
    parameter STEP    = 25,   // 1 tries every clock. A larger value is faster
    parameter LATENCY = 2,    // extra clocks for each memory read
    parameter LIMIT   = 8000  // give up after this many clocks
);
    localparam SIG  = 'h1000 / 4;    // results in RAM (see core_timer.S)
    localparam LOG  = 'h2000 / 4;    // handler log in RAM
    localparam SIGN = 10;

    logic        clock = 0, reset_n = 0, timer = 0;
    logic [63:0] mtime;
    logic        wrote, unused;
    logic [31:0] waddr, unused_addr;

    always #5 clock = ~clock;
    always_ff @(posedge clock) mtime <= reset_n ? mtime + 1 : 64'b0;

    axi_if bus0 (clock, reset_n);
    axi_if bus1 (clock, reset_n);

    riscv_core core (.bus0(bus0), .bus1(bus1), .clock(clock), .reset_n(reset_n), .mtime(mtime),
                     .soft_intr(1'b0), .timer_intr(timer), .irq_uart(1'b0));

    axi_memory #(.LATENCY(LATENCY)) imem (.bus(bus0), .clock(clock), .reset_n(reset_n), .write_seen(unused), .write_address(unused_addr));
    axi_memory #(.LATENCY(LATENCY)) dmem (.bus(bus1), .clock(clock), .reset_n(reset_n), .write_seen(wrote),  .write_address(waddr));

    // Every instruction in execute must be the one stored at its address.
    integer bad_fetch = 0;
    always @(negedge clock) begin
        if (reset_n && core.ex_valid && core.ex_instr !== imem.rom[core.ex_pc[13:2]]) begin
            bad_fetch = bad_fetch + 1;
            if (bad_fetch == 1)
                $display("FAIL t=%0t wrong instruction at pc=%h: got %h, expected %h", $time, core.ex_pc, core.ex_instr, imem.rom[core.ex_pc[13:2]]);
        end
    end

    logic [31:0] golden [0:SIGN-1];
    integer length, runs, bad, taken, cycles, cleared;
    logic   finished;

    // One run. The timer rises at clock "first" (never if negative).
    // If "again" is not 0, it rises again that many clocks after each time it is cleared.
    task run(input integer first, input integer again);
        integer due;
        @(negedge clock);
        reset_n = 0;  timer = 0;  due = first;  finished = 0;
        for (int i = 0; i < 4096; i++) dmem.ram[i] = 32'b0;
        repeat (3) @(negedge clock);
        reset_n = 1;
        cycles = 0;  cleared = 0;
        while (!finished && cycles < LIMIT) begin
            if (cycles == due) timer = 1;
            @(negedge clock);
            cycles = cycles + 1;
            if (wrote && waddr == 32'hF800_4000) begin
                timer = 0;  cleared = cleared + 1;
                if (again != 0) due = cycles + again;
            end
            if (wrote && waddr == 32'h0200_3FFC) finished = 1;
        end
    endtask

    task judge(input string kind, input integer when_, input logic once);
        logic ok;
        ok = finished;
        for (int i = 0; i < SIGN; i++) if (dmem.ram[SIG+i] !== golden[i]) ok = 0;
        if (dmem.ram[LOG+2] !== 32'd0) ok = 0;                // a wrong mcause was seen
        if (dmem.ram[LOG] !== cleared) ok = 0;                // the program was restarted by mistake
        if (once && cleared > 1) ok = 0;                      // one request, one interrupt
        runs  = runs + 1;
        taken = taken + dmem.ram[LOG];
        if (!ok) begin
            bad = bad + 1;
            if (bad <= 5)
                $display("FAIL %s=%0d: finished=%b interrupts=%0d mcause=%h wrong_causes=%0d s3=%h expected=%h",
                         kind, when_, finished, dmem.ram[LOG], dmem.ram[LOG+1], dmem.ram[LOG+2], dmem.ram[SIG+1], golden[1]);
        end
    endtask

    initial begin
        run(-1, 0);
        length = cycles;
        for (int i = 0; i < SIGN; i++) begin
            golden[i] = dmem.ram[SIG+i];
            $display("result %0d = %h", i, golden[i]);
        end
        // golden[3] is the loop counter in memory: it must be 3. The stack must be back in place.
        if (!finished || golden[3] !== 32'd3 || golden[9] !== 32'h0200_0800) begin
            $display("FAIL: the program does not work even without interrupts");
            $display("stopped after %0d clocks: pc=%h valid=%b instr=%h", cycles, core.ex_pc, core.ex_valid, core.ex_instr);
            $display("fetch done=%b alu done=%b memory done=%b trap pending=%b confirm=%b wrong instructions=%0d",
                     core.if_done, core.alu_done, core.mm_done, core.trap_pending, core.trap_confirm, bad_fetch);
            $finish;
        end
        $display("No interrupts: finished in %0d clocks", length);

        runs = 0;  bad = 0;  taken = 0;
        for (int t = 1; t < length; t = t + STEP) begin run(t, 0); judge("clock", t, 1'b1); end
        $display("One interrupt:     %0d runs, %0d wrong, %0d interrupts taken", runs, bad, taken);

        for (int p = 60; p < 260; p = p + STEP) begin run(p, p); judge("period", p, 1'b0); end
        $display("Repeated as well:  %0d runs, %0d wrong, %0d interrupts taken", runs, bad, taken);

        if (bad == 0 && taken > 0 && bad_fetch == 0) $display("PASS: %0d runs, 0 wrong", runs);
        else                       $display("FAIL: %0d runs, %0d wrong", runs, bad);
        $finish;
    end
endmodule
