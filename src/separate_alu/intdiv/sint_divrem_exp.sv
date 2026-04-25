module sint_divrem_exp #(
    parameter MWIDTH = 32, 
    parameter GRS_WIDTH = 3,
    parameter SWIDTH = $clog2(MWIDTH+GRS_WIDTH),
    parameter FSMWIDTH = 4
)(
    input   logic                      clk,
    input   logic                      rst_n,
    input   logic                      valid_i,
    input   logic                      iter_done_i,
    input   logic [FSMWIDTH - 1 :   0] state_i,
    input   logic [          -1 : -32] opa_i,
    input   logic [          -1 : -32] opb_i,
    input   logic [SWIDTH       :   0] num_lzc_i,
    input   logic [SWIDTH       :   0] den_lzc_i,
    output  logic [          12 :   0] interm_exp_o,
    output  logic [          12 :   0] exp_calc_o
);
    
    /********************************************************************
                        START OF EXPONENT CALCULATOR
    ********************************************************************/
    
    // EXP CALCULATOR SIGNALS
    logic [12:0] exp_calc_ai;
    logic [12:0] exp_calc_bi;
    logic        exp_calc_mode;

    // EXPONENT REGISTERS
    logic [12:0] interm_exp_reg;
    logic [12:0] new_exp_reg;
    logic        IsNewExpNeg_reg;

    
    addsub #(13) exp_calc (
        .opa_i(exp_calc_ai),
        .opb_i(exp_calc_bi),
        .mode_i(exp_calc_mode),
        .out(exp_calc_o)
    );

    always_ff @( posedge clk ) begin    : EXP_BUFFER
        if (!rst_n || !valid_i) begin
            interm_exp_reg <= 0;
        end
        else if (state_i < 2) begin
            interm_exp_reg <= exp_calc_o;
        end
    end

    always_ff @( posedge clk ) begin    : IS_NEWEXP_NEG
        if (!rst_n || !valid_i) begin
            IsNewExpNeg_reg <= 0;
        end
        else if (state_i == 4) begin
            IsNewExpNeg_reg <= new_exp_reg[12];
        end
    end

    always_comb begin   : EXP_ADDSUB_INPUTS
        if (iter_done_i) begin
            if (!IsNewExpNeg_reg && |new_exp_reg && !num_lzc_i[SWIDTH] && (new_exp_reg > num_lzc_i)) begin
                exp_calc_ai     = new_exp_reg;              // Gets the Normalized Exponent
                exp_calc_bi     = num_lzc_i;                // Subtracts leading zero if quotient mantissa has Hbit of 0
                exp_calc_mode   = 1;
            end
            else begin
                exp_calc_ai     = 0;                        // Normalized Exp = 0 for cases like:
                exp_calc_bi     = 0;                        //  - Negative New Exp
                exp_calc_mode   = 0;                        //  - Zero Quotient
            end
        end
        else begin                                          // DIVISION EXPONENT CALCULATION 
            case (state_i)
                0: begin
                    exp_calc_ai     = den_lzc_i;                    // Initial Normalization to make num and den ...
                    exp_calc_bi     = num_lzc_i;                    // ... within the range [0.5, 1)          
                    exp_calc_mode   = 1;                            // Stored in interm_exp_reg
                end
                1: begin
                    exp_calc_ai     = MWIDTH+GRS_WIDTH;         // Gets the Shift to Get the Quotient of Int Div
                    exp_calc_bi     = interm_exp_reg[12] ? (MWIDTH+GRS_WIDTH - (2**SWIDTH-1)) : interm_exp_reg[11:0];    
                    exp_calc_mode   = 1;                        //Stored in interm_exp_reg
                end
                default: begin
                    exp_calc_ai     = 0;
                    exp_calc_bi     = 0;
                    exp_calc_mode   = 0;
                end
            endcase
        end
    end

    /********************************************************************
                         END OF EXPONENT CALCULATOR
    ********************************************************************/

    always_comb begin
        interm_exp_o    = interm_exp_reg;
    end

endmodule