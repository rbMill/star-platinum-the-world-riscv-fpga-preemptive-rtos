import axi_write_pkg::*;

module axi_write_data_ch #(
    parameter AXI_DATA_WIDTH = 32,
    parameter MAX_BURST_LENGTH = 2
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   axi_write_master_state_t        next_state,

    input   logic                    [7:0]  next_count,
    input   logic                           next_count_match,

    input   logic   [  AXI_DATA_WIDTH-1:0]  store_data  [0:MAX_BURST_LENGTH-1],
    input   logic   [AXI_DATA_WIDTH/8-1:0]  store_mask,

    output  logic   [  AXI_DATA_WIDTH-1:0]  axi_wdata,
    output  logic   [AXI_DATA_WIDTH/8-1:0]  axi_wstrb,
    output  logic                           axi_wlast,
    output  logic                           axi_wvalid
);


    always_ff @( posedge axi_clock ) begin : axi_wdata_update
        if (~axi_reset_n)
            axi_wdata <= (AXI_DATA_WIDTH)'(0);
        else if (next_state == WRITE_DATA)
            axi_wdata <= store_data[next_count[0]];
    end


    always_ff @( posedge axi_clock ) begin : axi_wstrb_update
        if (~axi_reset_n)
            axi_wstrb <= (AXI_DATA_WIDTH/8)'(0);
        else if (next_state == WRITE_DATA)
            axi_wstrb <= store_mask;
    end


    always_ff @( posedge axi_clock ) begin : axi_wlast_update
        if (~axi_reset_n)
            axi_wlast <= 1'b0;
        else
            axi_wlast <= next_count_match & (next_state == WRITE_DATA);
    end


    always_ff @( posedge axi_clock ) begin : axi_wvalid_update
        if (~axi_reset_n)
            axi_wvalid <= 1'b0;
        else
            axi_wvalid <= (next_state == WRITE_DATA);
    end
    
    
endmodule