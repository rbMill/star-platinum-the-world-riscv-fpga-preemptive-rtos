import typedefs::*;

module divsqrt_special_op (
    input   logic        valid_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    output  logic [63:0] result_o,
    output  logic        isSpecial_o,
    output  logic        isInvalidOp_o,
    output  logic        intcomp_o,
    output  logic        nv_o,
    output  logic        dz_o
);
    
    typedef enum logic [1:0] { 
        QNAN,
        SNAN,
        INF,
        NORM
    } fp_opcat_t;

    // IS DOUBLE SIGNAL
    logic isDouble;

    // FP CATEGORY SIGNAL
    fp_opcat_t fpa_cat;
    fp_opcat_t fpb_cat;

    // OTHER SIGNALS
    logic fpa_isZero;
    logic fpb_isZero;
    logic isInvalidOp;
    logic isSpecial;

    always_comb begin   : ISDOUBLE
        isDouble = &ctrl_i[2:1];
    end

    always_comb begin   : FPA_CATEGORY
        if ((isDouble && &opa_i[62:51]) || (~isDouble && &opa_i[59:51])) begin
            fpa_cat = QNAN;
        end
        else if ( ((isDouble && &opa_i[62:52]) || (~isDouble && &opa_i[59:52])) && ~|opa_i[51:0] ) begin
            fpa_cat = INF;
        end
        else if ( (isDouble && &opa_i[62:52]) || (~isDouble && &opa_i[59:52]) ) begin
            fpa_cat = SNAN;
        end
        else begin
            fpa_cat = NORM;
        end
    end

    always_comb begin   : FPB_CATEGORY
        if ((isDouble && &opb_i[62:51]) || (~isDouble && &opb_i[59:51])) begin
            fpb_cat = QNAN;
        end
        else if ( (((isDouble && &opb_i[62:52]) || (~isDouble && &opb_i[59:52])) && ~|opb_i[51:0]) ) begin
            fpb_cat = INF;
        end
        else if ( (isDouble && &opb_i[62:52]) || (~isDouble && &opb_i[59:52]) ) begin
            fpb_cat = SNAN;
        end
        else begin
            fpb_cat = NORM;
        end
    end
    

    always_comb begin   : FPAB_ZERO
        fpa_isZero = (opa_i == 64'h0000_0000_0000_0000 || opa_i == 64'h8000_0000_0000_0000);
        fpb_isZero = (opb_i == 64'h0000_0000_0000_0000 || opb_i == 64'h8000_0000_0000_0000);
    end

    always_comb begin   : RESULT_ISSPECIAL_OUTPUT
        case (div_sqrt_opmode_t'(ctrl_i))
            INT_DIV: begin
                if (~|opb_i[31:0]) begin                            // Divisor == 0
                    result_o    = {32'd0, {32{1'b1}}};
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if ((opa_i[31] && ~|opa_i[30:0]) && &opb_i[31:0]) begin    // Overflow == 0
                    result_o    = opa_i;
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1 || &opb_i[31:0]) begin    // Division by 1 or -1
                    result_o    = &opb_i[31:0] ? ~opa_i + 1 : opa_i;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 0;
                end
            end
            INT_REM: begin
                if (~|opb_i[31:0]) begin                            // Divisor == 0
                    result_o    = opa_i;
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1 || &opb_i[31:0]) begin    // Remainder by 1 or -1
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 0;
                end
            end
            UINT_DIV: begin
                if (~|opb_i[31:0]) begin
                    result_o    = {32'd0, {32{1'b1}}};
                    isInvalidOp = 1;
                    isSpecial = 0;
                end 
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1) begin                    // Division by 1
                    result_o    = opa_i;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 0;
                end
            end
            UINT_REM: begin
                if (~|opb_i[31:0]) begin                            // Divisor == 0
                    result_o    = opa_i;
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1) begin                    // Remainder by 1
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 0;
                end
            end
            FP32_DIV, FP64_DIV: begin
                if (fpa_cat == SNAN || fpb_cat == SNAN || fpa_cat == QNAN || fpb_cat == QNAN) begin
                    result_o    = 64'h7FF8_0000_0000_0000;           // Canonical NaN
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if ( (fpa_isZero && fpb_isZero) || (fpa_cat == INF && fpb_cat == INF)) begin
                    result_o    = 64'h7FF8_0000_0000_0000;           // Canonical NaN
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if ( fpb_isZero || fpa_cat == INF ) begin
                    result_o    = {opa_i[63] ^ opb_i[63], 63'h7FF0_0000_0000_0000};
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if ( fpa_isZero || fpb_cat == INF) begin
                    result_o    = {opa_i[63] ^ opb_i[63], 63'h0000_0000_0000_0000};
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 0;
                end
            end
            FP32_SQRT, FP64_SQRT: begin
                if (fpa_cat == SNAN || fpa_cat == QNAN) begin
                    result_o    = 64'h7FF8_0000_0000_0000;           // Canonical NaN
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else if (fpa_cat == INF && !opa_i[63]) begin
                    result_o    = 64'h7FF0_0000_0000_0000;           // Positive Infinity
                    isInvalidOp = 0;
                    isSpecial   = 1;
                end
                else if ( fpa_isZero ) begin
                    result_o    = opa_i;  
                    isInvalidOp = 0;
                    isSpecial   = 1;         
                end
                else if ( opa_i[63] ) begin
                    result_o    = 64'h7FF8_0000_0000_0000;           // Canonical NaN
                    isInvalidOp = 1;
                    isSpecial   = 0;
                end
                else begin
                    result_o    = 0;
                    isInvalidOp = 0;
                    isSpecial   = 0;
                end
            end
        endcase
    end

    always_comb begin   : INT_COMPLEMENT_OUTPUT
        intcomp_o = (div_sqrt_opmode_t'(ctrl_i) == INT_DIV) && (opb_i[31:0] == 1 || &opb_i[31:0]) && (opa_i[31] ^ opb_i[31]);
    end

    always_comb begin   : INVALID_OUTPUT
        case (div_sqrt_opmode_t'(ctrl_i))
            FP32_DIV, FP64_DIV: begin
                if (fpa_cat == SNAN || fpb_cat == SNAN || (fpa_isZero && fpb_isZero) || (fpa_cat == INF && fpb_cat == INF)) begin
                    nv_o = 1;
                end
                else begin
                    nv_o = 0;
                end
            end
            FP32_SQRT, FP64_SQRT: begin
                if (fpa_cat == SNAN || (~fpa_isZero && (fpa_cat != QNAN) && opa_i[63])) begin
                    nv_o = 1;
                end
                else begin
                    nv_o = 0;
                end
            end
            default: nv_o = 0;
        endcase
    end

    always_comb begin   : DIVIDE_BY_ZERO_OUTPUT
        dz_o = (div_sqrt_opmode_t'(ctrl_i) == FP32_DIV || div_sqrt_opmode_t'(ctrl_i) == FP64_DIV) && 
               (~(fpa_isZero || fpa_cat != NORM) && fpb_isZero);
    end

    always_comb begin
        isInvalidOp_o   = isInvalidOp && valid_i;
        isSpecial_o     = isSpecial && valid_i;
    end

endmodule