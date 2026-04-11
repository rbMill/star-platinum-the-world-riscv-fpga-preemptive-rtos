import axi_write_pkg::*;

module axi_write_state (
    input   logic                       axi_clock,
    input   logic                       axi_reset_n,

    input   logic                       store_enable,
    input   logic                       store_ack,
    input   logic                       count_match,

    input   logic                       axi_awready,
    input   logic                       axi_wready,
    input   logic                       axi_bvalid,

    output  axi_write_master_state_t    state,
    output  axi_write_master_state_t    next_state
);


    always_comb begin : next_state_set
        case (state)
            WRITE_IDLE  : next_state = store_enable ? WRITE_ADDR : WRITE_IDLE;
            WRITE_ADDR  : next_state = axi_awready ? WRITE_DATA : WRITE_ADDR;
            WRITE_DATA  : next_state = (axi_wready & count_match) ? WRITE_RESP : WRITE_DATA;
            WRITE_RESP  : next_state = axi_bvalid ? WRITE_DONE : WRITE_RESP;
            WRITE_DONE  : next_state = store_ack ? WRITE_IDLE : WRITE_DONE;
            default     : next_state = WRITE_IDLE;
        endcase
    end


    always_ff @( posedge axi_clock ) begin : state_update
        if (~axi_reset_n)
            state <= WRITE_IDLE;
        else
            state <= next_state;
    end
    
endmodule