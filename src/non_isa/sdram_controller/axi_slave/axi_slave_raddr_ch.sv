import axi_slave_pkg::*;

module axi_slave_raddr_ch #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32,
    parameter AXI_USER_WIDTH = 36
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   axi_slave_state_t               state,
    input   axi_slave_state_t               next_state,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    // input   logic   [AXI_ADDR_WIDTH-1:0]    axi_araddr,
    // input   logic                  [7:0]    axi_arlen,
    input   logic                  [2:0]    axi_arsize,
    input   logic   [AXI_USER_WIDTH-1:0]    axi_aruser,
    input   logic                           axi_arvalid,
    output  logic                           axi_arready,

    // output  logic   [AXI_ADDR_WIDTH-1:0]    read_start_addr,
    // input   logic                  [7:0]    read_length,
    output  logic                           read_enable,
    output  logic                           atomic,
    output  logic                  [2:0]    atomic_op,
    output  logic   [AXI_DATA_WIDTH-1:0]    atomic_data
);


    always_ff @( posedge axi_clock ) begin : arready_update
        if (~axi_reset_n)
            axi_arready <= 1'b0;
        else
            axi_arready <= (next_state == READ_ADDR);
    end


    // always_ff @( posedge axi_clock ) begin : read_start_addr_update
    //     if (~axi_reset_n)
    //         read_start_addr <= (AXI_ADDR_WIDTH)'(0);
    //     else if (state == READ_ADDR)
    //         read_start_addr <= axi_araddr;
    // end


    always_ff @( posedge axi_clock ) begin : read_enable_update
        if (~axi_reset_n)
            read_enable <= 1'b0;
        else if (state == READ_ADDR)
            read_enable <= 1'b1;
        else if (state == IDLE)
            read_enable <= 1'b0;
    end


    always_ff @( posedge axi_clock ) begin : atomic_update
        if (~axi_reset_n)
            atomic <= 1'b0;
        else if (state == READ_ADDR)
            atomic <= axi_aruser[AXI_USER_WIDTH-1] & |axi_aruser[AXI_USER_WIDTH-2:AXI_USER_WIDTH-4];
        else if (state == IDLE)
            atomic <= 1'b0;
    end


    always_ff @( posedge axi_clock ) begin : atomic_op_update
        if (~axi_reset_n)
            atomic_op <= 3'b0;
        else if (state == READ_ADDR)
            atomic_op <= axi_aruser[AXI_USER_WIDTH-2:AXI_USER_WIDTH-4];
    end


    always_ff @( posedge axi_clock ) begin : atomic_data_update
        if (~axi_reset_n)
            atomic_data <= (AXI_DATA_WIDTH)'(0);
        else if (state == READ_ADDR)
            atomic_data <= (AXI_DATA_WIDTH)'(axi_aruser);
    end

    
endmodule