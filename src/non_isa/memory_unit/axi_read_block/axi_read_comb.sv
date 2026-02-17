
module axi_read_comb import axi_read_pkg::*; (
    input   axi_read_state_t    state,
    input   logic   [ 2:0]      count,
    input   logic   [ 2:0]      max_count,
    input   logic   [31:0]      axi_rd_addr,
    input   logic               axi_rd_valid,
    input   logic   [ 2:0]      axi_rd_length,
    input   logic   [ 2:0]      axi_rd_size,
    input   logic               axi_arready,
    input   logic               axi_rvalid,
    output  axi_read_state_t    next_state,
    output  logic   [ 2:0]      next_count,
    output  logic               next_rd_done,
    output  logic   [ 7:0]      next_arlen,
    output  logic   [ 2:0]      next_arsize,
    output  logic               next_arvalid,
    output  logic   [ 2:0]      buffer_addr,
    output  logic               buffer_write
);


    always_comb begin : state_update
        case (state)
            IDLE        :   next_state = axi_rd_valid ? READ_ADDR : IDLE;
            READ_ADDR   :   next_state = axi_arready ? READ_DATA : READ_ADDR;
            READ_DATA   :   next_state = ((count == 0) & axi_rvalid) ? READ_DONE : READ_DATA;
            READ_DONE   :   next_state = IDLE;
            default : next_state = IDLE;
        endcase
    end


    always_comb begin : count_update
        case (state)
            READ_ADDR   :   next_count = axi_rd_length;
            READ_DATA   :   next_count = (axi_rvalid) ? count - 1'b1 : count; 
            default: next_count = count; 
        endcase
    end


    always_comb begin : rd_done_update
        next_rd_done = (state == READ_DATA) & (count == 0) & axi_rvalid;
    end


    always_comb begin : arlen_update
        next_arlen = {5'b0, axi_rd_length};
    end


    always_comb begin : arsize_update
        next_arsize = axi_rd_size;
    end


    always_comb begin : arvalid_update
        next_arvalid = ((state == IDLE) & axi_rd_valid) | ((state == READ_ADDR) & ~axi_arready);
    end


    always_comb begin : buffer_addr_update
        buffer_addr = max_count - count;
    end


    always_comb begin : buffer_write_update
        buffer_write = (state == READ_DATA) & axi_rvalid;
    end

    
endmodule