import axi_write_pkg::*;

module axi_write_addr_ch #(
    parameter AXI_ID_WIDTH = 8,
    parameter AXI_ADDR_WIDTH = 32,
    
    parameter AXI_ID = 0 
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,
    
    input   axi_write_master_state_t        next_state,

    input   logic   [AXI_ADDR_WIDTH-1:0]    start_address,
    input   logic                  [7:0]    length,
    input   logic                  [2:0]    size,

    input   logic                           atomic,

    output  logic   [  AXI_ID_WIDTH-1:0]    axi_awid,
    output  logic   [AXI_ADDR_WIDTH-1:0]    axi_awaddr,
    output  logic                  [7:0]    axi_awlen,
    output  logic                  [2:0]    axi_awsize,
    output  logic                  [1:0]    axi_awburst,
    output  logic                  [2:0]    axi_awprot,
    output  logic                           axi_awlock,
    output  logic                           axi_awvalid
);


    always_ff @( posedge axi_clock ) begin : axi_awid_update
        if (~axi_reset_n)
            axi_awid <= (AXI_ID_WIDTH)'(AXI_ID);
    end


    always_ff @( posedge axi_clock ) begin : axi_awaddr_update
        if (~axi_reset_n)
            axi_awaddr <= (AXI_ADDR_WIDTH)'(0);
        else if (next_state == WRITE_ADDR)
            axi_awaddr <= start_address;
    end


    always_ff @( posedge axi_clock ) begin : axi_awlen_update
        if (~axi_reset_n)
            axi_awlen <= 8'b0;
        else if (next_state == WRITE_ADDR)
            axi_awlen <= length;
    end


    always_ff @( posedge axi_clock ) begin : axi_awsize_update
        if (~axi_reset_n)
            axi_awsize <= 3'b0;
        else if (next_state == WRITE_ADDR)
            axi_awsize <= size;
    end


    always_ff @( posedge axi_clock ) begin : axi_awburst_update
        if (~axi_reset_n)
            axi_awburst <= 2'b1;
    end


    always_ff @( posedge axi_clock ) begin : axi_awprot_update
        if (~axi_reset_n)
            axi_awprot <= 3'b0;
    end

    // Reserved for atomic acquire/release
    always_ff @( posedge axi_clock ) begin : axi_awlock_update
        if (~axi_reset_n)
            axi_awlock <= 1'b0;
        else if (next_state == WRITE_ADDR)
            axi_awlock <= atomic;
    end


    always_ff @( posedge axi_clock ) begin : axi_awvalid_update
        if (~axi_reset_n)
            axi_awvalid <= 1'b0;
        else
            axi_awvalid <= (next_state == WRITE_ADDR);
    end

    
endmodule