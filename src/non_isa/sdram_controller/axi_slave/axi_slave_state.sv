import axi_slave_pkg::*;

module axi_slave_state (
    input   logic                       axi_clock,
    input   logic                       axi_reset_n,

    input   logic                       axi_arlock,
    input   logic                       axi_arvalid,
    input   logic                       axi_arready,
    input   logic                       axi_rvalid,
    input   logic                       axi_rready,
    input   logic                       axi_awlock,
    input   logic                       axi_awvalid,
    input   logic                       axi_awready,
    input   logic                       write_enable,
    input   logic                       write_ready,
    input   logic                       axi_bvalid,
    input   logic                       axi_bready,

    input   logic                       addr_match,

    output  axi_slave_state_t           state,
    output  axi_slave_state_t           next_state
);


    always_comb begin : next_state_set
        if (addr_match)
            case (state)
                IDLE        : begin
                    if (axi_arvalid)
                        next_state = READ_ADDR;
                    else if (axi_awvalid)
                        next_state = WRITE_ADDR;
                    else
                        next_state = IDLE; 
                end

                READ_ADDR   : next_state = (axi_arvalid & axi_arready) ? READ_DATA  : READ_ADDR;
                READ_DATA   : next_state = ( axi_rvalid &  axi_rready) ? IDLE       : READ_DATA;

                WRITE_ADDR  : next_state = (axi_awvalid & axi_awready) ? WRITE_DATA : WRITE_ADDR;
                WRITE_DATA  : next_state = (write_enable & write_ready) ? WRITE_RESP : WRITE_DATA;
                WRITE_RESP  : next_state = ( axi_bvalid &  axi_bready) ? IDLE       : WRITE_RESP;

                default     : next_state = state;
            endcase
        else
            next_state = state;
    end
    

    always_ff @( posedge axi_clock ) begin : state_update
        if (~axi_reset_n)
            state <= IDLE;
        else
            state <= next_state;
    end
    
endmodule