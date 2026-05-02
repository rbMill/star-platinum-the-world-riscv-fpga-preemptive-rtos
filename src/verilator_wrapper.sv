`include "include/define.vh"


module verilator_wrapper (
    input   logic           clock,
    input   logic           reset_n,

    `RD_MASTER_AXI_IN_IF(0),
    `RD_MASTER_AXI_OUT_IF(0),
    `WR_MASTER_AXI_IN_IF(0),
    `WR_MASTER_AXI_OUT_IF(0),
    `RD_MASTER_AXI_IN_IF(1),
    `RD_MASTER_AXI_OUT_IF(1),
    `WR_MASTER_AXI_IN_IF(1),
    `WR_MASTER_AXI_OUT_IF(1)
);

    logic   [63:0]  mtime;
    logic           irq_uart;
    logic           soft_intr;
    logic           timer_intr;

    always_ff @( posedge clock ) begin : mtime_update
        if (~reset_n)
            mtime <= 64'b0;
        else
            mtime <= mtime + 1'b1;
    end

    core_wrapper core (.*);

    string dump_file = "sim.fst";
    initial begin

        if ($value$plusargs("dumpfile=%s", dump_file)) begin
            $display("Dump file set to %s", dump_file);
        end

        $dumpfile(dump_file);
        $dumpvars(0, core);
    end
    
endmodule