import sdram_typedefs::*;

module sdram_write_check #(
    parameter ROW_WIDTH = 13,
    parameter BANK_WIDTH = 2
) (
    input   logic                       clock,
    input   logic                       reset_n,

    input   sdram_state_t               state,

    input   logic   [BANK_WIDTH-1:0]    address_bank,
    input   logic   [ ROW_WIDTH-1:0]    address_row,

    output  logic                       row_match
);

    logic   active;

    logic   [ROW_WIDTH-1:0]     active_row;
    logic   [BANK_WIDTH-1:0]    active_bank;


    always_ff @( posedge clock ) begin : active_update
        if (~reset_n)
            active <= 1'b0;
        else if (state == ACTIVE)
            active <= 1'b1;
        else if (state == PRECHARGE)
            active <= 1'b0;
    end


    always_ff @( posedge clock ) begin : active_row_update
        if (~reset_n)
            active_row <= (ROW_WIDTH)'(0);
        else if (state == ACTIVE)
            active_row <= address_row;
    end


    always_ff @( posedge clock ) begin : active_bank_update
        if (~reset_n)
            active_bank <= (BANK_WIDTH)'(0);
        else if (state == ACTIVE)
            active_bank <= address_bank;
    end


    always_comb begin : match_set
        row_match = active & (address_bank == active_bank) & (address_row == active_row);
    end

    
endmodule