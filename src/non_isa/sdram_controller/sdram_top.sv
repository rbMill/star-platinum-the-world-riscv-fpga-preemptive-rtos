import sdram_typedefs::*;

module sdram_top #(
    parameter ROW_WIDTH     = 13,
    parameter COL_WIDTH     = 9,
    parameter DATA_WIDTH    = 32,
    parameter BANK_WIDTH    = 2,
    parameter MASK_WIDTH    = 4,

    parameter CAS_LENGTH    = 3,
    parameter BURST_LENGTH  = 8,
    parameter tINIT_US      = 100,
    parameter tWR_NS        = 15,
    parameter tRP_NS        = 18,
    parameter tRC_NS        = 60,
    parameter tRCD_NS       = 18,
    parameter tRFC_NS       = 80,
    parameter tXSR_NS       = 80,
    parameter tRAS_NS       = 42,
    parameter tREF_MS       = 64,
    parameter tMRD_CLK      = 2,

    parameter [63:0] CLK_FREQ   = 100_000_000
) (
    // AXI side
    input   logic                       clock,
    input   logic                       reset_n,

    input   logic   [ROW_WIDTH+COL_WIDTH+BANK_WIDTH+1:0] address,

    input   logic   [DATA_WIDTH-1:0]    write_data,
    input   logic   [MASK_WIDTH-1:0]    write_mask,
    input   logic                       write_en,
    // input   logic                       write_double,
    output  logic   [DATA_WIDTH-1:0]    read_data   [0:BURST_LENGTH-1],
    input   logic                       read_en,
    output  logic                       r_valid,
    input   logic                       r_ack,
    output  logic                       write_ready,

    output  logic   [DATA_WIDTH-1:0]    data_out,
    output  logic                       data_en,    

    // SDRAM side
    output  logic                       SDRAM_CLK,
    output  logic                       SDRAM_CKE,
    input   logic   [DATA_WIDTH-1:0]    SDRAM_DQ,
    output  logic   [MASK_WIDTH-1:0]    SDRAM_DQM,
    output  logic   [ ROW_WIDTH-1:0]    SDRAM_ADDR,
    output  logic   [BANK_WIDTH-1:0]    SDRAM_BA,
    output  logic                       SDRAM_CS_N,
    output  logic                       SDRAM_WE_N,
    output  logic                       SDRAM_CAS_N,
    output  logic                       SDRAM_RAS_N
);

    localparam ROW_COUNT = 2**ROW_WIDTH;
    // localparam ADDRESS_WIDTH = ROW_WIDTH + COL_WIDTH + BANK_WIDTH + 2;

    localparam tWR_CLK  = (tWR_NS  * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;
    localparam tRP_CLK  = (tRP_NS  * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;
    localparam tRC_CLK  = (tRC_NS  * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;
    localparam tRCD_CLK = (tRCD_NS * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;
    localparam tRFC_CLK = (tRFC_NS * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;
    localparam tXSR_CLK = (tXSR_NS * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;
    localparam tRAS_CLK = (tRAS_NS * CLK_FREQ + 1_000_000_000 - 1) / 1_000_000_000;


    sdram_state_t   state;
    sdram_state_t   next_state;

    logic   [23:0]  count;
    logic   [23:0]  next_count;

    logic   [ ROW_WIDTH-1:0]    address_row;
    logic   [ COL_WIDTH-1:0]    address_col;
    logic   [BANK_WIDTH-1:0]    address_bank;

    logic   reset_refresh_counter;
    logic   refresh_required;

    logic   count_zero;
    logic   row_match;

    sdram_state state_block (.*);

    sdram_refresh_counter #(
        .ROW_COUNT  (ROW_COUNT),
        .tREF_MS    (tREF_MS),
        .CLK_FREQ   (CLK_FREQ)
    ) refresh_counter (.*);

    sdram_counter #(
        .ROW_COUNT  (ROW_COUNT),
        .CAS_LENGTH (CAS_LENGTH),
        .BURST_LENGTH(BURST_LENGTH),
        .tINIT_US   (tINIT_US),
        .tWR_CLK    (tWR_CLK),
        .tRP_CLK    (tRP_CLK),
        .tRCD_CLK   (tRCD_CLK),
        .tRFC_CLK   (tRFC_CLK),
        .tRAS_CLK   (tRAS_CLK),
        .tMRD_CLK   (tMRD_CLK),
        .CLK_FREQ   (CLK_FREQ)
    ) counter (.*);

    sdram_command command (.*);

    sdram_data_control data (.*);

    sdram_write_check check (.*);


    always_comb begin : clock_ready_passthrough
        SDRAM_CLK = clock;
        write_ready = row_match & (next_state == WRITE);
    end


    always_comb begin : address_split
        address_bank = address[BANK_WIDTH+ROW_WIDTH+COL_WIDTH+1:ROW_WIDTH+COL_WIDTH+2];
        address_row  = address[ROW_WIDTH+COL_WIDTH+1:COL_WIDTH+2];
        address_col  = address[COL_WIDTH+1:2];
    end


    always_comb begin : reset_refresh_counter_set
        reset_refresh_counter = (next_state == REFRESH) | ((next_state == INIT_AUTO) & refresh_required);
    end

    
endmodule