import sdram_typedefs::*;


module sdram_counter #(
    parameter ROW_COUNT     = 8192,

    parameter CAS_LENGTH    = 3,
    parameter BURST_LENGTH  = 8,
    parameter tINIT_US      = 100,
    parameter tWR_CLK       = 2,
    parameter tRP_CLK       = 2,
    parameter tRCD_CLK      = 2,
    parameter tRFC_CLK      = 8,
    parameter tRAS_CLK      = 5,
    parameter tMRD_CLK      = 2,

    parameter [63:0] CLK_FREQ = 100_000_000
) (
    input   logic           clock,
    input   logic           reset_n,
    input   sdram_state_t   next_state,
    input   logic           reset_refresh_counter,
    output  logic   [23:0]  count,
    output  logic           count_zero
);

    localparam [23:0] START_COUNT = 24'(CLK_FREQ / 1_000_000 * tINIT_US);

    // logic   [23:0]  count;
    logic   [23:0]  next_count;


    always_comb begin : next_count_set
        if (~|count)
            case (next_state)
                INIT_PRECHARGE  : next_count = 24'(tRP_CLK);
                INIT_AUTO       : next_count = 24'(2 * ROW_COUNT);
                INIT_WAIT       : next_count = 24'(tRFC_CLK);
                CONFIG_MODE     : next_count = 24'(tMRD_CLK);
                ACTIVE          : next_count = 24'(tRCD_CLK);
                READ_CMD        : next_count = 24'(CAS_LENGTH);
                READ_DATA       : next_count = 24'(BURST_LENGTH-1);
                // WRITE           : next_count = 24'(tWR_CLK);
                // WRITE_2         : next_count = 24'(tWR_CLK);
                ACTIVE_WAIT     : next_count = 24'(tRAS_CLK);
                PRECHARGE       : next_count = 24'(tRP_CLK);
                REFRESH         : next_count = 24'(tRFC_CLK);
                default: next_count = count;
            endcase
        else if (next_state == INIT_AUTO)
            next_count = count - reset_refresh_counter;
        else
            next_count = count - 1'b1;
    end


    always_ff @( posedge clock ) begin : count_update
        if (~reset_n)
            count <= START_COUNT;
        else
            count <= next_count;
    end


    always_comb begin : count_zero_set
        count_zero = ~|count;
    end

    
endmodule