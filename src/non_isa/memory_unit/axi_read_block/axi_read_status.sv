import axi_read_pkg::*;

module axi_read_status #(
    parameter AXI_ADDR_WIDTH = 32
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,
    
    input   logic   [AXI_ADDR_WIDTH-1:0]    start_address,

    input   axi_read_master_state_t         next_state,

    output  logic                           read_ready,
    output  logic   [AXI_ADDR_WIDTH-1:0]    read_addr,
    output  logic                           read_valid
);


    always_ff @( posedge axi_clock ) begin : read_ready_update
        if (~axi_reset_n)
            read_ready <= 1'b1;
        else
            read_ready <= (next_state == READ_IDLE);
    end


    always_ff @( posedge axi_clock ) begin : read_addr_update
        if (~axi_reset_n)
            read_addr <= (AXI_ADDR_WIDTH)'(0);
        else if (next_state == READ_ADDR)
            read_addr <= start_address;
    end


    always_ff @( posedge axi_clock ) begin : read_valid_update
        if (~axi_reset_n)
            read_valid <= 1'b0;
        else
            read_valid <= (next_state == READ_DONE);
    end


endmodule