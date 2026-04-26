import typedefs::*;

module sint_divrem_special_op (
    input   logic        valid_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    output  logic [63:0] result_o,
    output  logic        isSpecial_o,
    output  logic        intcomp_o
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

    always_comb begin   : RESULT_ISSPECIAL_OUTPUT
        case (div_sqrt_opmode_t'(ctrl_i))
            INT_DIV: begin
                if (~|opb_i[31:0]) begin                            // Divisor == 0
                    result_o    = {32'd0, {32{1'b1}}};
                    isSpecial   = 1;
                end
                else if ((opa_i[31] && ~|opa_i[30:0]) && &opb_i[31:0]) begin    // Overflow == 0
                    result_o    = opa_i;
                    isSpecial   = 1;
                end
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1 || &opb_i[31:0]) begin    // Division by 1 or -1
                    result_o    = &opb_i[31:0] ? ~opa_i + 1 : opa_i;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isSpecial   = 0;
                end
            end
            INT_REM: begin
                if (~|opb_i[31:0]) begin                            // Divisor == 0
                    result_o    = opa_i;
                    isSpecial   = 1;
                end
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1 || &opb_i[31:0]) begin    // Remainder by 1 or -1
                    result_o    = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isSpecial   = 0;
                end
            end
            UINT_DIV: begin
                if (~|opb_i[31:0]) begin
                    result_o    = {32'd0, {32{1'b1}}};
                    isSpecial   = 1;
                end 
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1) begin                    // Division by 1
                    result_o    = opa_i;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isSpecial   = 0;
                end
            end
            UINT_REM: begin
                if (~|opb_i[31:0]) begin                            // Divisor == 0
                    result_o    = opa_i;
                    isSpecial   = 1;
                end
                else if (~|opa_i[31:0]) begin                       // Dividend == 0
                    result_o    = 0;
                    isSpecial   = 1;
                end
                else if (opb_i[31:0] == 1) begin                    // Remainder by 1
                    result_o    = 0;
                    isSpecial   = 1;
                end
                else begin
                    result_o    = 0;
                    isSpecial   = 0;
                end
            end
            default: begin                
                    result_o    = 0;
                    isSpecial   = 0;
            end
        endcase
    end

    always_comb begin   : INT_COMPLEMENT_OUTPUT
        intcomp_o = (div_sqrt_opmode_t'(ctrl_i) == INT_DIV) && (opb_i[31:0] == 1 || &opb_i[31:0]) && (opa_i[31] ^ opb_i[31]);
    end
    
    always_comb begin
        isSpecial_o     = isSpecial && valid_i;
    end

endmodule