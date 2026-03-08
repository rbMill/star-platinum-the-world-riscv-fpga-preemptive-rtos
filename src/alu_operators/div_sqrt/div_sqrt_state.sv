module div_sqrt_state (
    input   logic       clk,
    input   logic       rst_n,
    input   logic       valid_i,
    input   logic [2:0] opmode_i,
    output  logic [3:0] state_o
);
    
    /****************************************************
                            OPMODE
                        0 - FP64 DIV
                        1 - FP32 DIV
                        2 - INT32 DIV
                        3 - INT32 REM
                        4 - FP64 SQRT
                        5 - FP32 SQRT
    ****************************************************/

    logic [3:0] next_state;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (~rst_n) begin
            state_o <= 0;
        end
        else if (valid_i) begin
            state_o <= next_state;
        end
    end

    always_comb begin
        case (opmode_i)
            0, 3 : 
                if (state_o < 5) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end
            1, 2 : 
                if (state_o < 4) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end 
            4 : 
                if (state_o < 9) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end 
            5 : 
                if (state_o < 7) begin
                    next_state = state_o + 1; 
                end
                else begin
                    next_state = 0;
                end 
            default: next_state = 0; 
        endcase
    end

endmodule