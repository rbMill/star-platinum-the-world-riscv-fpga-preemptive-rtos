module divsqrt_state #(parameter FSMWIDTH = 4) (
    input   logic                    clk,
    input   logic                    rst_n,
    input   logic                    valid_i,
    input   logic                    iter_done_i,
    input   logic [           2 : 0] ctrl_i,
    output  logic [FSMWIDTH - 1 : 0] state_o,
    output  logic                    valid_o
);

    /********************************************************************
                             START OF STATE LOGIC
    ********************************************************************/   
    logic [FSMWIDTH - 1 : 0] state;
    logic [FSMWIDTH - 1 : 0] next_state;

    always_ff @( posedge clk or negedge rst_n ) begin : STATE
        if (!rst_n) begin
            state <= 0;
        end
        else if (!valid_i) begin
            state <= 0;
        end
        else begin
            state <= next_state;
        end
    end
     
    always_comb begin   : NEXT_STATE
        if ( (({ctrl_i[2], ctrl_i[0]} == 0 && state == 5)  ||
              ({ctrl_i[2], ctrl_i[0]} == 1 && state == 6)  ||
              ( ctrl_i[2] && iter_done_i) )) begin
            next_state = 0;
        end
        else begin
            next_state = state + 1;
        end
    end

    /********************************************************************
                              END OF STATE LOGIC
    ********************************************************************/    

    always_comb begin : STATE_OUTPUT
        state_o = state;
    end

    always_comb begin   : OUTPUT_VALID
        if ({ctrl_i[2], ctrl_i[0]} == 0) begin
            valid_o = state == 5;
        end
        else if ({ctrl_i[2], ctrl_i[0]} == 1) begin
            valid_o = state == 6;
        end
        else if (ctrl_i[2]) begin
            valid_o = iter_done_i;
        end
        else begin
            valid_o = 0;
        end
    end

endmodule