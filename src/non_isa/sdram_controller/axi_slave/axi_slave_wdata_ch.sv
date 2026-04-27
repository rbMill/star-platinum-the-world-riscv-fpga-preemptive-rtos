import axi_slave_pkg::*;

module axi_slave_wdata_ch #(
    parameter AXI_DATA_WIDTH = 32
) (
    input   logic                       axi_clock,
    input   logic                       axi_reset_n,

    input   axi_slave_state_t           state,
    input   axi_slave_state_t           next_state,

    input   logic                           excl_fail,

    input   logic   [AXI_DATA_WIDTH-1:0]    axi_wdata,
    input   logic   [AXI_DATA_WIDTH/8-1:0]  axi_wstrb,

    input   logic                           axi_wvalid,
    output  logic                           axi_wready,

    output  logic                           write_enable,
    input   logic                           write_ready,

    output  logic   [AXI_DATA_WIDTH-1:0]    write_data,
    output  logic   [AXI_DATA_WIDTH/8-1:0]  write_mask
);


    always_comb begin : axi_wready_set
        axi_wready = write_ready;
    end


    always_ff @( posedge axi_clock ) begin : write_enable_update
        if (~axi_reset_n)
            write_enable <= 1'b0;
        else if (state == WRITE_DATA)
            write_enable <= axi_wvalid | (write_enable & ~write_ready);
        else if (state != WRITE_DATA)
            write_enable <= write_enable & ~write_ready;
    end


    always_ff @( posedge axi_clock ) begin : write_data_update
        if (~axi_reset_n)
            write_data <= (AXI_DATA_WIDTH)'(0);
        else if (~write_enable | write_ready)
            write_data <= axi_wdata;
    end


    always_ff @( posedge axi_clock ) begin : write_mask_update
        if (~axi_reset_n)
            write_mask <= (AXI_DATA_WIDTH/8-1)'(0);
        else if (~write_enable | write_ready)
            write_mask <= axi_wstrb & ~{4{excl_fail}};
    end

    
endmodule