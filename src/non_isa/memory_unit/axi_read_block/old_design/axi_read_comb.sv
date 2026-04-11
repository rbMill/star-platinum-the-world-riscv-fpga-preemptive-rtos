
module axi_read_comb import axi_read_pkg::*; #(
    parameter logic [7:0]   AXI_ID = 8'b0
) (
    input   axi_read_state_t    state,
    input   logic   [ 2:0]      count,
    input   logic   [ 2:0]      max_count,
    input   logic   [31:0]      axi_rd_addr,
    input   logic               axi_rd_valid,
    input   logic   [ 2:0]      axi_rd_length,
    input   logic   [ 2:0]      axi_rd_size,
    input   logic               axi_arready,
    input   logic   [ 7:0]      axi_rid,
    input   logic               axi_rvalid,
    input   logic   [31:0]      axi_addr_val,
    input   logic               axi_rd_done,
    output  axi_read_state_t    next_state,
    output  logic   [ 2:0]      next_count,
    output  logic               next_rd_done,
    output  logic   [ 7:0]      next_arlen,
    output  logic   [ 2:0]      next_arsize,
    output  logic               next_arvalid,
    output  logic   [31:0]      next_addr_val,
    output  logic   [ 2:0]      buffer_addr,
    output  logic               buffer_write
);


    always_comb begin : state_update
        case (state)
            READ_IDLE   :   next_state = axi_rd_valid ? READ_ADDR : READ_IDLE;
            READ_ADDR   :   next_state = axi_arready ? READ_DATA : READ_ADDR;
            READ_DATA   :   next_state = ((count == 0) & axi_rvalid & (axi_rid == AXI_ID)) ? READ_DONE : READ_DATA;
            READ_DONE   :   next_state = READ_IDLE;
            default : next_state = READ_IDLE;
        endcase
    end


    always_comb begin : count_update
        case (state)
            READ_ADDR   :   next_count = axi_rd_length;
            READ_DATA   :   next_count = (axi_rvalid & (axi_rid == AXI_ID)) ? count - 1'b1 : count; 
            default: next_count = count; 
        endcase
    end


    always_comb begin : rd_done_update
        if ((state == READ_DATA) & (count == 0) & (axi_rid == AXI_ID) & axi_rvalid)
            next_rd_done = 1'b1;
        else if ((state == READ_IDLE) & axi_rd_valid)
            next_rd_done = 1'b0;
        else
            next_rd_done = axi_rd_done;
    end


    always_comb begin : arlen_update
        next_arlen = {5'b0, axi_rd_length};
    end


    always_comb begin : arsize_update
        next_arsize = axi_rd_size;
    end


    always_comb begin : arvalid_update
        next_arvalid = ((state == READ_IDLE) & axi_rd_valid) | ((state == READ_ADDR) & ~axi_arready);
    end


    always_comb begin : addr_val_update
        next_addr_val = ((state == READ_IDLE) & axi_rd_valid) ? axi_rd_addr : axi_addr_val;
    end


    always_comb begin : buffer_addr_update
        buffer_addr = max_count - count;
    end


    always_comb begin : buffer_write_update
        buffer_write = (state == READ_DATA) & axi_rvalid & (axi_rid == AXI_ID);
    end

    
endmodule