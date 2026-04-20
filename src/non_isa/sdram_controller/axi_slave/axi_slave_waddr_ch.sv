import axi_slave_pkg::*;

module axi_slave_waddr_ch (
    input   logic                   axi_clock,
    input   logic                   axi_reset_n,

    input   axi_slave_state_t       state,
    input   axi_slave_state_t       next_state,

    input   logic                   axi_awvalid,
    output  logic                   axi_awready
);


    always_ff @( posedge axi_clock ) begin : axi_awready_update
        if (~axi_reset_n)
            axi_awready <= 1'b0;
        else
            axi_awready <= (next_state == WRITE_ADDR);
    end

    
endmodule