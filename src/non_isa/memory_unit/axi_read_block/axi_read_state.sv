import axi_read_pkg::*;

module axi_read_state (
    input   logic                   axi_clock,
    input   logic                   axi_reset_n,

    input   logic                   read_enable,
    input   logic                   read_ack,
    input   logic                   count_match,

    input   logic                   axi_arready,
    input   logic                   axi_rvalid,

    output  axi_read_master_state_t state,
    output  axi_read_master_state_t next_state
);


    always_comb begin : next_state_set
        case (state)
            IDLE        : next_state = read_enable ? READ_ADDR : IDLE;
            READ_ADDR   : next_state = axi_arready ? READ_DATA : READ_ADDR;
            READ_DATA   : next_state = (axi_rvalid & count_match) ? READ_DONE : READ_DATA;
            READ_DONE   : next_state = read_ack ? IDLE : READ_DONE;
            default     : next_state = IDLE;
        endcase
    end


    always_ff @( posedge axi_clock ) begin : state_update
        if (~axi_reset_n)
            state <= IDLE;
        else
            state <= next_state;
    end

    
endmodule