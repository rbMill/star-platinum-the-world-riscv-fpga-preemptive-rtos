import sdram_typedefs::*;


module sdram_data_control #(
    parameter   ROW_WIDTH   = 13,
    parameter   COL_WIDTH   = 9,
    parameter   DATA_WIDTH  = 32,
    parameter   BANK_WIDTH  = 2,
    parameter   MASK_WIDTH  = 4,

    parameter   CAS_LENGTH  = 3
) (
    input   logic                       clock,
    input   logic                       reset_n,
    input   sdram_state_t               next_state,
    input   logic   [ ROW_WIDTH-1:0]    address_row,
    input   logic   [ COL_WIDTH-1:0]    address_col,
    input   logic   [BANK_WIDTH-1:0]    address_bank,
    input   logic   [DATA_WIDTH-1:0]    write_data,
    input   logic   [MASK_WIDTH-1:0]    write_mask,
    output  logic   [DATA_WIDTH-1:0]    read_data,
    output  logic                       r_valid,
    input   logic                       r_ack,
    output  logic                       w_done,
    output  logic   [DATA_WIDTH-1:0]    SDRAM_DQ,
    output  logic   [BANK_WIDTH-1:0]    SDRAM_BA,
    output  logic   [ ROW_WIDTH-1:0]    SDRAM_ADDR,
    output  logic   [MASK_WIDTH-1:0]    SDRAM_DQM
);


    always_ff @( posedge clock ) begin : sdram_dq_update
        if (~reset_n)
            SDRAM_DQ <= (DATA_WIDTH)'bZ;
        else if (next_state == WRITE)
            SDRAM_DQ <= write_data;
        else
            SDRAM_DQ <= (DATA_WIDTH)'bZ;
    end


    always_ff @( posedge clock ) begin : sdram_dqm_update
        if (~reset_n)
            SDRAM_DQM <= (MASK_WIDTH)'b0;
        else
            SDRAM_DQM <= write_mask;
    end


    always_ff @( posedge clock ) begin : sdram_ba_update
        if (~reset_n)
            SDRAM_BA <= (BANK_WIDTH)'b0;
        else if (next_state == CONFIG_MODE)
            SDRAM_BA <= (BANK_WIDTH)'b0;
        else
            SDRAM_BA <= address_bank;
    end


    always_ff @( posedge clock ) begin : sdram_addr_update
        if (~reset_n)
            SDRAM_ADDR <= (ROW_WIDTH)'b0;
        else if (next_state == CONFIG_MODE)
            SDRAM_ADDR <= {(ROW_WIDTH - 7)'b0, 3'(CAS_LENGTH), 3'b0};
        else if (next_state == ACTIVE)
            SDRAM_ADDR <= address_row;
        else if (next_state inside {READ_CMD, WRITE})
            SDRAM_ADDR <= {(ROW_WIDTH - COL_WIDTH)'b0, address_col};
    end


    always_ff @( posedge clock ) begin : read_data_update
        if (~reset_n)
            read_data <= (DATA_WIDTH)'b0;
        else if (next_state == READ_DATA)
            read_data <= SDRAM_DQ;
    end


    always_ff @( posedge clock ) begin : rvalid_update
        if (~reset_n)
            rvalid <= 1'b0;
        else if (next_state == READ_DATA)
            rvalid <= 1'b1;
        else if (r_ack)
            rvalid <= 1'b0;
    end

    
endmodule