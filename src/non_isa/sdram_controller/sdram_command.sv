import sdram_typedefs::*;

module sdram_command (
    input   logic               clock,
    input   logic               reset_n,
    input   sdram_state_t       next_state,
    input   logic               count_zero,
    input   logic               refresh_required,

    output  logic               SDRAM_CKE,
    output  logic               SDRAM_CS_N,
    output  logic               SDRAM_WE_N,
    output  logic               SDRAM_CAS_N,
    output  logic               SDRAM_RAS_N
);


    always_ff @( posedge clock ) begin : clock_enable_update
        if (~reset_n)
            SDRAM_CKE <= 1'b1;
    end


    always_ff @( posedge clock ) begin : cs_n_update
        if (~reset_n)
            SDRAM_CS_N <= 1'b0;
    end


    always_ff @( posedge clock ) begin : we_n_update
        if (~reset_n)
            SDRAM_WE_N <= 1'b1;
        else if (count_zero)
            case (next_state)
                INIT_PRECHARGE  : SDRAM_WE_N <= 1'b0;
                CONFIG_MODE     : SDRAM_WE_N <= 1'b0;
                WRITE           : SDRAM_WE_N <= 1'b0;
                // WRITE_2         : SDRAM_WE_N <= 1'b0;
                PRECHARGE       : SDRAM_WE_N <= 1'b0;

                default: SDRAM_WE_N <= 1'b1;
            endcase
        else
            SDRAM_WE_N <= 1'b1;
    end


    always_ff @( posedge clock ) begin : cas_n_update
        if (~reset_n)
            SDRAM_CAS_N <= 1'b1;
        else if (count_zero)
            case (next_state)
                INIT_AUTO       : SDRAM_CAS_N <= ~refresh_required;
                CONFIG_MODE     : SDRAM_CAS_N <= 1'b0;
                READ_CMD        : SDRAM_CAS_N <= 1'b0;
                WRITE           : SDRAM_CAS_N <= 1'b0;
                // WRITE_2         : SDRAM_CAS_N <= 1'b0;
                REFRESH         : SDRAM_CAS_N <= 1'b0;

                default: SDRAM_CAS_N <= 1'b1;
            endcase
        else
            SDRAM_CAS_N <= (next_state == INIT_AUTO) ? ~refresh_required : 1'b1;
    end


    always_ff @( posedge clock ) begin : ras_n_update
        if (~reset_n)
            SDRAM_RAS_N <= 1'b1;
        else if (count_zero)
            case (next_state)
                INIT_PRECHARGE  : SDRAM_RAS_N <= 1'b0;
                INIT_AUTO       : SDRAM_RAS_N <= ~refresh_required;
                CONFIG_MODE     : SDRAM_RAS_N <= 1'b0;
                PRECHARGE       : SDRAM_RAS_N <= 1'b0;
                REFRESH         : SDRAM_RAS_N <= 1'b0;
                ACTIVE          : SDRAM_RAS_N <= 1'b0;

                default: SDRAM_RAS_N <= 1'b1;
            endcase
        else
            SDRAM_RAS_N <= (next_state == INIT_AUTO) ? ~refresh_required : 1'b1;
    end

    
endmodule