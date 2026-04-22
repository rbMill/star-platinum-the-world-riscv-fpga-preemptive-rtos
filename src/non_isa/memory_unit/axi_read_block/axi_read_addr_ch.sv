import axi_read_pkg::*;

module axi_read_addr_ch #(
    parameter AXI_ID_WIDTH = 8,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_USER_WIDTH = 37,
    parameter AXI_DATA_WIDTH = 32,

    parameter AXI_ID = 0
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   axi_read_master_state_t         next_state,

    input   logic   [AXI_ADDR_WIDTH-1:0]    start_address,
    input   logic                  [7:0]    length,
    input   logic                  [2:0]    size,

    input   logic                           atomic,
    input   logic                  [3:0]    atomic_op,
    input   logic   [AXI_DATA_WIDTH-1:0]    atomic_data,

    output  logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    output  logic   [AXI_ADDR_WIDTH-1:0]    axi_araddr,
    output  logic                  [7:0]    axi_arlen,
    output  logic                  [2:0]    axi_arsize,
    output  logic                  [1:0]    axi_arburst,
    output  logic                           axi_arlock,
    output  logic                  [2:0]    axi_arprot,
    output  logic   [AXI_USER_WIDTH-1:0]    axi_aruser,
    output  logic                           axi_arvalid
);


    always_ff @( posedge axi_clock ) begin : axi_arid_update
        if (~axi_reset_n)
            axi_arid <= (AXI_ID_WIDTH)'(AXI_ID);
    end


    always_ff @( posedge axi_clock ) begin : axi_araddr_update
        if (~axi_reset_n)
            axi_araddr <= (AXI_ADDR_WIDTH)'(0);
        else if (next_state == READ_ADDR)
            axi_araddr <= start_address;
    end


    always_ff @( posedge axi_clock ) begin : axi_arlen_update
        if (~axi_reset_n)
            axi_arlen <= 8'b0;
        else if (next_state == READ_ADDR)
            axi_arlen <= length;
    end


    always_ff @( posedge axi_clock ) begin : axi_arsize_update
        if (~axi_reset_n)
            axi_arsize <= 3'b0;
        else if (next_state == READ_ADDR)
            axi_arsize <= size;
    end


    always_ff @( posedge axi_clock ) begin : axi_burst_update
        if (~axi_reset_n)
            axi_arburst <= 2'b1;
    end

    // Reserved for atomic release/acquire
    always_ff @( posedge axi_clock ) begin : axi_arlock_update
        if (~axi_reset_n)
            axi_arlock <= 1'b0;
        else
            axi_arlock <= atomic & ~|atomic_op;
    end


    always_ff @( posedge axi_clock ) begin : axi_arprot_update
        if (~axi_reset_n)
            axi_arprot <= 3'b0;
    end

    // Reserved for atomic instructions
    always_ff @( posedge axi_clock ) begin : axi_aruser_update
        if (~axi_reset_n)
            axi_aruser <= (AXI_USER_WIDTH)'(0);
        else if (next_state == READ_ADDR)
            axi_aruser <= (AXI_USER_WIDTH)'({atomic, atomic_op, atomic_data});
        else
            axi_aruser <= (AXI_USER_WIDTH)'(0);
    end


    always_ff @( posedge axi_clock ) begin : axi_arvalid_update
        if (~axi_reset_n)
            axi_arvalid <= 1'b0;
        else
            axi_arvalid <= (next_state == READ_ADDR);
    end

    
endmodule