import typedefs::*;

module divsqrt_state (
    input   logic       clk,
    input   logic       rst_n,
    input   logic       valid_i,
    input   logic       isSpecialOrInvalidOp_i,
    input   logic       isEqualDiv_i,
    input   logic [2:0] ctrl_i,
    output  logic [3:0] state_o,
    output  logic       valid_o
);
    
    logic [3:0] next_state;
    always_ff @( posedge clk or negedge rst_n ) begin   : CURRENT_STATE
        if (~rst_n) begin
            state_o <= 0;
        end
        else if (isSpecialOrInvalidOp_i || ~valid_i) begin
            state_o <= 0;
        end
        else if (valid_i) begin
            state_o <= next_state;
        end
    end

    always_comb begin   : NEXT_STATE
        case (div_sqrt_opmode_t'(ctrl_i))
            UINT_DIV, FP32_DIV: 
                if (isEqualDiv_i) begin
                    next_state = 4;
                end
                else if (state_o < 4) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end 
            INT_DIV, FP64_DIV : 
                if (isEqualDiv_i) begin
                    next_state = 4;
                end
                else if (state_o < 5) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end
            INT_REM, UINT_REM, FP32_SQRT : 
                if (((div_sqrt_opmode_t'(ctrl_i) == INT_REM) || (div_sqrt_opmode_t'(ctrl_i) == UINT_REM)) && isEqualDiv_i) begin
                    next_state = 6;
                end
                else if (state_o < 6) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end 
            FP64_SQRT : 
                if (state_o < 8) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end 
        endcase
    end

    always_comb begin   : VALID_OUTPUT
        case (div_sqrt_opmode_t'(ctrl_i))
            UINT_DIV, FP32_DIV: 
                valid_o = (state_o == 4 || isSpecialOrInvalidOp_i) && valid_i;
            INT_DIV, FP64_DIV : 
                valid_o = (state_o == 5 || isSpecialOrInvalidOp_i) && valid_i;
            INT_REM, UINT_REM, FP32_SQRT : 
                valid_o = (state_o == 6 || isSpecialOrInvalidOp_i) && valid_i;
            FP64_SQRT : 
                valid_o = (state_o == 8 || isSpecialOrInvalidOp_i) && valid_i;
        endcase
    end

endmodule