
module axi_read_top import axi_read_pkg::*; #(
    parameter logic [7:0]   AXI_ID = 8'b0
) (
    axi_if  bus,

    input   logic   [31:0]  axi_rd_addr,
    input   logic           axi_rd_valid,
    input   logic   [ 2:0]  axi_rd_length,
    input   logic   [ 2:0]  axi_rd_size,
    output  logic           axi_rd_done,
    output  logic   [31:0]  axi_addr_val,
    output  logic   [31:0]  axi_rd_out  [0:7]
);

    axi_read_state_t state;
    axi_read_state_t next_state;

    logic   [2:0]   count;
    logic   [2:0]   next_count;
    logic   [2:0]   max_count;

    logic   [2:0]   buffer_addr;
    logic           buffer_write;

    logic   [7:0]   next_arlen;
    logic   [2:0]   next_arsize;
    logic           next_arvalid;
    
    logic   [31:0]  next_addr_val;
    logic           next_rd_done;


    axi_read_fsm #(
        .AXI_ID (AXI_ID)
    ) fsm (.*);

    axi_read_comb #(
        .AXI_ID (AXI_ID)
    ) comb (
        .*,
        .axi_arready    (bus.axi_arready),
        .axi_rid        (bus.axi_rid),
        .axi_rvalid     (bus.axi_rvalid)
    );

    
endmodule