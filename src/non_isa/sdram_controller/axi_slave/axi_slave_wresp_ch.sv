import axi_slave_pkg::*;

module axi_slave_wresp_ch #(
    parameter AXI_ID_WIDTH = 9
) (
    input   logic                   axi_clock,
    input   logic                   axi_reset_n,

    input   axi_slave_state_t       state,
    input   axi_slave_state_t       next_state,

    input   logic                       excl_success,

    input   logic   [AXI_ID_WIDTH-1:0]  axi_awid,
    output  logic   [AXI_ID_WIDTH-1:0]  axi_bid,

    input   logic                       axi_awlock,
    output  logic                [1:0]  axi_bresp,

    output  logic                       axi_bvalid
);


    always_ff @( posedge axi_clock ) begin : axi_bid_update
        if (~axi_reset_n)
            axi_bid <= (AXI_ID_WIDTH)'(0);
        else if (state == WRITE_ADDR)
            axi_bid <= axi_awid;
    end


    always_ff @( posedge axi_clock ) begin : axi_bresp_update
        if (~axi_reset_n)
            axi_bresp <= 2'b0;
        else if (state == WRITE_ADDR)
            axi_bresp <= {1'b0, axi_awlock & excl_success};
    end


    always_ff @( posedge axi_clock ) begin : axi_bvalid_update
        if (~axi_reset_n)
            axi_bvalid <= 1'b0;
        else
            axi_bvalid <= (next_state == WRITE_RESP);
    end

    
endmodule