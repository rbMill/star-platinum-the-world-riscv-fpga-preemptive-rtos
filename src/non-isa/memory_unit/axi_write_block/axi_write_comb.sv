import axi_write_pkg::*;


module axi_write_comb (
    input   axi_write_state_t   state,
    input   logic               axi_wr_valid,
    input   logic   [31:0]      axi_wr_addr,
    input   logic   [31:0]      axi_wr_data,
    input   logic   [ 1:0]      axi_wr_size,
    input   logic               axi_awready,
    input   logic               axi_wready,
    input   logic   [ 7:0]      axi_bid,
    input   logic   [ 1:0]      axi_bresp,
    input   logic   [ 7:0]      axi_buser,
    input   logic               axi_bvalid,
    input   logic               axi_bready,
    output  axi_write_state_t   next_state,
    output  logic   [31:0]      next_axi_awaddr,
    output  logic               next_axi_awvalid,
    output  logic   [31:0]      next_axi_wdata,
    output  logic   [ 3:0]      next_axi_wstrb,
    output  logic               next_axi_wvalid,
    output  logic               next_axi_bready,
    output  logic               next_axi_wr_done
);


    always_comb begin : state_update
        case (state)
            IDLE          : next_state = axi_wr_valid ? WRITE_ADDRESS : IDLE;
            WRITE_ADDRESS : next_state = axi_awready ? WRITE_DATA : WRITE_ADDRESS;
            WRITE_DATA    : next_state = axi_wready  ? WRITE_RESP : WRITE_DATA;
            WRITE_RESP    : next_state = (axi_bvalid & axi_bready) ? IDLE : WRITE_RESP;
            default       : next_state = IDLE;
        endcase
    end


    always_comb begin : axi_awaddr_update
        next_axi_awaddr = axi_wr_addr;
    end


    always_comb begin : axi_awvalid_update
        next_axi_awvalid = ((state == WRITE_ADDRESS) & ~axi_awready) | ((state == IDLE) & axi_wr_valid);
    end


    always_comb begin : axi_wdata_update
        next_axi_wdata = axi_wr_data;
    end


    always_comb begin : axi_wstrb_update
        case (axi_wr_size)
            2'b00   : case (axi_wr_addr[1:0])
                2'b00  : next_axi_wstrb = 4'b0001; 
                2'b01  : next_axi_wstrb = 4'b0010; 
                2'b10  : next_axi_wstrb = 4'b0100; 
                2'b11  : next_axi_wstrb = 4'b1000; 
                default: next_axi_wstrb = 4'bX;
            endcase

            2'b01   : case (axi_wr_addr[1:0])
                2'b00  : next_axi_wstrb = 4'b0011;
                2'b10  : next_axi_wstrb = 4'b1100; 
                default: next_axi_wstrb = 4'bX;
            endcase

            2'b11   : next_axi_wstrb = 4'b1111;

            default : next_axi_wstrb = 4'bX;
        endcase
    end


    always_comb begin : axi_wvalid_update
        next_axi_wvalid = ((state == WRITE_DATA) & ~axi_wready) | ((state == WRITE_ADDRESS) & axi_awready);
    end


    always_comb begin : axi_bready_update
        next_axi_bready = (state == WRITE_RESP) & axi_bvalid & ~axi_bready;
    end


    always_comb begin : axi_wr_done_update
        next_axi_wr_done = (state == WRITE_RESP) & axi_bvalid & ~axi_bready;
    end

    
endmodule