import axi_slave_pkg::*;

module axi_slave_addr_cntr #(
    parameter AXI_ADDR_WIDTH = 32
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   axi_slave_state_t               state,
    input   axi_slave_state_t               next_state,

    input   logic   [AXI_ADDR_WIDTH-1:0]    axi_araddr,
    input   logic                  [7:0]    axi_arlen,

    input   logic   [AXI_ADDR_WIDTH-1:0]    axi_awaddr,
    input   logic                  [7:0]    axi_awlen,

    input   logic                           addr_increment,

    output  logic                           addr_match,
    output  logic   [AXI_ADDR_WIDTH-1:0]    addr_count,
    output  logic                           next_addr_match,
    output  logic                  [2:0]    index
);

    logic   [AXI_ADDR_WIDTH-1:0]    next_addr_count;
    logic   [AXI_ADDR_WIDTH-1:0]    addr_end;


    always_comb begin : addr_set
        case (state)
            READ_ADDR   : next_addr_count = axi_araddr;
            READ_DATA   : next_addr_count = (addr_increment & ~addr_match) ? addr_count + (AXI_ADDR_WIDTH)'(4) : addr_count;
            WRITE_ADDR  : next_addr_count = axi_awaddr;
            WRITE_DATA  : next_addr_count = (addr_increment & ~addr_match) ? addr_count + (AXI_ADDR_WIDTH)'(4) : addr_count;
            default     : next_addr_count = addr_count;
        endcase

        next_addr_match = (next_addr_count == addr_end);

        index = next_addr_count[4:2];
    end


    always_ff @( posedge axi_clock ) begin : addr_count_update
        if (~axi_reset_n)
            addr_count <= '0;
        else
            addr_count <= next_addr_count;
    end


    always_ff @( posedge axi_clock ) begin : addr_end_update
        if (~axi_reset_n)
            addr_end <= '0;
        else if (state == READ_ADDR)
            addr_end <= axi_araddr + (AXI_ADDR_WIDTH)'({axi_arlen, 2'b0});
        else if (state == WRITE_ADDR)
            addr_end <= axi_awaddr + (AXI_ADDR_WIDTH)'({axi_awlen, 2'b0});
    end


    always_ff @( posedge axi_clock ) begin : addr_match_update
        if (~axi_reset_n)
            addr_match <= 1'b0;
        else
            addr_match <= next_addr_match;
    end

    
endmodule