import axi_slave_pkg::*;

module axi_slave_rdata_ch #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_DATA_WIDTH = 32
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   axi_slave_state_t               state,
    input   axi_slave_state_t               next_state,
    input   logic                           next_addr_match,

    input   logic                  [2:0]    index,

    input   logic                           excl_success,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    input   logic                           axi_arlock,
    output  logic   [  AXI_ID_WIDTH-1:0]    axi_rid,
    output  logic   [AXI_DATA_WIDTH-1:0]    axi_rdata,
    output  logic                  [1:0]    axi_rresp,
    output  logic                           axi_rlast,
    output  logic                           axi_rvalid,
    input   logic                           axi_rready,

    input   logic   [AXI_DATA_WIDTH-1:0]    read_data   [0:7],
    input   logic                           read_valid
    // output  logic                           read_ack
);

    logic   lock_request;


    always_ff @( posedge axi_clock ) begin : lock_request_update
        if (~axi_reset_n)
            lock_request <= 1'b0;
        else if (state == READ_ADDR)
            lock_request <= axi_arlock;
    end


    always_ff @( posedge axi_clock ) begin : axi_rid_update
        if (~axi_reset_n)
            axi_rid <= (AXI_ID_WIDTH)'(0);
        else if (state == READ_ADDR)
            axi_rid <= axi_arid;
    end


    always_ff @( posedge axi_clock ) begin : axi_rdata_update
        if (~axi_reset_n)
            axi_rdata <= (AXI_DATA_WIDTH)'(0);
        else if (state == READ_DATA)
            axi_rdata <= read_data[index];
    end


    always_ff @( posedge axi_clock ) begin : axi_rresp_update
        if (~axi_reset_n)
            axi_rresp <= 2'b0;
        else if (state == READ_DATA)
            axi_rresp <= lock_request ? {1'b0, excl_success} : 2'b0;
    end


    always_ff @( posedge axi_clock ) begin : axi_rlast_update
        if (~axi_reset_n)
            axi_rlast <= 1'b0;
        else
            axi_rlast <= next_addr_match & (next_state == READ_DATA);
    end


    always_ff @( posedge axi_clock ) begin : axi_rvalid_update
        if (~axi_reset_n)
            axi_rvalid <= 1'b0;
        else if (state == READ_DATA)
            axi_rvalid <= read_valid & axi_rready & (next_state == READ_DATA);
        else
            axi_rvalid <= 1'b0;
    end

    
endmodule