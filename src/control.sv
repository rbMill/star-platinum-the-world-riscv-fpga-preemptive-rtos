`ifndef FSM_DEFINED
`define FSM_DEFINED

typedef enum reg [2:0] {
    STATE_FETCH,
    STATE_DECODE,
    STATE_EXECUTE,
    STATE_MEMACESS,
    STATE_WRITEBACK,
    STATE_HALT
} fsm_state_e;

module control_unit (
    input clk,
    input rst
);

    fsm_state_e state; 

    always @(posedge clk) begin
        if (rst)
            state = STATE_FETCH;
        
    end
    
endmodule
`endif