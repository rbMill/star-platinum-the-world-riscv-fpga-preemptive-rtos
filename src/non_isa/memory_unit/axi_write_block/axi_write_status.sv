import axi_write_pkg::*;

module axi_write_status (
    input   logic                       axi_clock,
    input   logic                       axi_reset_n,

    input   axi_write_master_state_t    next_state,

    input   logic   [1:0]               axi_bresp,
    input   logic                       axi_bvalid,
    output  logic                       axi_bready,

    output  logic                       store_done
);


    always_ff @( posedge axi_clock ) begin : axi_bready_update
        if (~axi_reset_n)
            axi_bready <= 1'b0;
        else
            axi_bready <= (next_state == WRITE_RESP);
    end


    always_ff @( posedge axi_clock ) begin : store_done_update
        if (~axi_reset_n)
            store_done <= 1'b0;
        else
            store_done <= (next_state == WRITE_DONE);
    end

    
endmodule