import axi_read_pkg::*;

module axi_read_data_ch #(
    parameter AXI_ID_WIDTH     = 8,
    parameter AXI_DATA_WIDTH   = 32,
    parameter MAX_BURST_LENGTH = 2,

    parameter AXI_ID = 0
) (
    input   logic                   axi_clock,
    input   logic                   axi_reset_n,

    input   axi_read_master_state_t         state,
    input   axi_read_master_state_t         next_state,
    input   logic                  [7:0]    count,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_rid,
    input   logic   [AXI_DATA_WIDTH-1:0]    axi_rdata,
    input   logic                  [1:0]    axi_rresp,
    input   logic                           axi_rlast,
    input   logic                           axi_rvalid,

    output  logic                           axi_rready,

    output  logic                           read_error,
    output  logic   [AXI_DATA_WIDTH-1:0]    read_data   [0:MAX_BURST_LENGTH-1]
);


    always_ff @( posedge axi_clock ) begin : axi_rready_update
        if (~axi_reset_n)
            axi_rready <= 1'b0;
        else
            axi_rready <= (next_state == READ_DATA);
    end

    // Reserved for accessing address not in memory space
    always_ff @( posedge axi_clock ) begin : read_error_update
        if (~axi_reset_n)
            read_error <= 1'b0;
        else if (next_state == READ_DONE)
            read_error <= (axi_rid != AXI_ID);
    end


    generate
        for (genvar i = 0; i < MAX_BURST_LENGTH; i++) begin
            always_ff @( posedge axi_clock ) begin : read_data_update
                if (~axi_reset_n)
                    read_data[i] <= (AXI_DATA_WIDTH)'(0);
                else if (axi_rvalid & (state == READ_DATA) & (count == i))
                    read_data[i] <= axi_rdata;
            end
        end
    endgenerate

    
endmodule