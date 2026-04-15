import sdram_typedefs::*;


module sdram_data_control #(
    parameter   ROW_WIDTH   = 13,
    parameter   COL_WIDTH   = 9,
    parameter   DATA_WIDTH  = 32,
    parameter   BANK_WIDTH  = 2,
    parameter   MASK_WIDTH  = 4,

    parameter   CAS_LENGTH   = 3,
    parameter   BURST_LENGTH = 8
) (
    input   logic                       clock,
    input   logic                       reset_n,
    input   sdram_state_t               state,
    input   sdram_state_t               next_state,
    input   logic             [23:0]    count,
    input   logic                       count_zero,
    input   logic   [ ROW_WIDTH-1:0]    address_row,
    input   logic   [ COL_WIDTH-1:0]    address_col,
    input   logic   [BANK_WIDTH-1:0]    address_bank,
    input   logic   [DATA_WIDTH-1:0]    write_data  [0:1],
    input   logic   [MASK_WIDTH-1:0]    write_mask,
    input   logic                       write_double,
    output  logic   [DATA_WIDTH-1:0]    read_data   [0:BURST_LENGTH-1],
    output  logic                       r_valid,
    input   logic                       r_ack,
    output  logic                       w_done,
    input   logic                       w_ack,
    output  logic                       data_en,
    output  logic   [DATA_WIDTH-1:0]    data_out,
    input   logic   [DATA_WIDTH-1:0]    SDRAM_DQ,
    output  logic   [BANK_WIDTH-1:0]    SDRAM_BA,
    output  logic   [ ROW_WIDTH-1:0]    SDRAM_ADDR,
    output  logic   [MASK_WIDTH-1:0]    SDRAM_DQM
);

    localparam INDEX_WIDTH = $clog2(BURST_LENGTH);

    logic [INDEX_WIDTH-1:0] index;
    logic [ DATA_WIDTH-1:0] DQ_buffer;


    always_comb begin : index_set
        index = (INDEX_WIDTH)'(~count);
    end


    always_ff @( posedge clock ) begin : dq_buffer_update
        if (~reset_n)
            DQ_buffer <= DATA_WIDTH'(0);
        else
            DQ_buffer <= SDRAM_DQ;
    end


    always_ff @( posedge clock ) begin : data_out_update
        if (~reset_n)
            data_out <= '0;
        else if (count_zero & (next_state == WRITE_1))
            data_out <= write_data[0];
        else if (count_zero & (next_state == WRITE_2))
            data_out <= write_data[1];
        else
            data_out <= '0;
    end


    always_ff @( posedge clock ) begin : data_en_update
        if (~reset_n)
            data_en <= 1'b0;
        else if (count_zero & (next_state == WRITE_1))
            data_en <= 1'b1;
        else if (count_zero & (next_state == WRITE_2))
            data_en <= 1'b1;
        else
            data_en <= 1'b0;
    end


    always_ff @( posedge clock ) begin : sdram_dqm_update
        if (~reset_n)
            SDRAM_DQM <= '0;
        else if (count_zero & (next_state == WRITE_1))
            SDRAM_DQM <= ~write_mask;
        else if (count_zero & (next_state == WRITE_2))
            SDRAM_DQM <= ~write_mask;
        else if (next_state == READ_DATA)
            SDRAM_DQM <= '0;
        else
            SDRAM_DQM <= '0;
    end


    always_ff @( posedge clock ) begin : sdram_ba_update
        if (~reset_n)
            SDRAM_BA <= '0;
        else if (next_state == CONFIG_MODE)
            SDRAM_BA <= '0;
        else
            SDRAM_BA <= address_bank;
    end


    always_ff @( posedge clock ) begin : sdram_addr_update
        if (~reset_n)
            SDRAM_ADDR <= '0;
        else if (next_state inside {INIT_PRECHARGE, PRECHARGE})
            SDRAM_ADDR <= 13'h0400;
        else if (next_state == CONFIG_MODE)
            SDRAM_ADDR <= {(ROW_WIDTH - 10)'(0), 1'b1, 2'b0, 3'(CAS_LENGTH), 1'b0, 3'(INDEX_WIDTH)};
        else if (next_state == ACTIVE)
            SDRAM_ADDR <= address_row;
        else if (next_state inside {READ_CMD, WRITE_1})
            SDRAM_ADDR <= {(ROW_WIDTH - COL_WIDTH)'(0), address_col};
        else if (next_state == WRITE_2)
            SDRAM_ADDR <= {(ROW_WIDTH - COL_WIDTH)'(0), address_col[8:1], ~address_col[0]};
    end


    always_ff @( posedge clock ) begin : read_data_update
        if (~reset_n)
            read_data <= '{BURST_LENGTH{(DATA_WIDTH)'(0)}};
        else if (state == READ_DATA)
            read_data[index] <= DQ_buffer;
    end


    always_ff @( posedge clock ) begin : r_valid_update
        if (~reset_n)
            r_valid <= 1'b0;
        else if (count_zero & (state == READ_DATA))
            r_valid <= 1'b1;
        else if (r_ack)
            r_valid <= 1'b0;
    end


    always_ff @( posedge clock ) begin : w_done_update
        if (~reset_n)
            w_done <= 1'b0;
        else if (count_zero & (next_state == (write_double ? WRITE_2: WRITE_1)))
            w_done <= 1'b1;
        else if (w_ack)
            w_done <= 1'b0;
    end

    
endmodule