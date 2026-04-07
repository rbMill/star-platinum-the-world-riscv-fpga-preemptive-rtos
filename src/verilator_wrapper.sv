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


    core_wrapper core (.*);


    initial begin
        string dump_file = "sim.vcd";

        if ($value$plusargs("dumpfile=%s", dump_file)) begin
            $display("Dump file set to %s", dump_file);
        end

        $dumpfile(dump_file);
        $dumpvars(0, core);
    end
    
endmodule