`ifndef REG_IF_ID
`define REG_IF_ID

module pipereg_if_id #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input                    clk,
    input                    rst_n,
    input                    stall_decode_n,
    input                    flush_decode,
    input       [AWIDTH-1:0] instr_fetch,
    input       [AWIDTH-1:0] pc_fetch,
    input       [AWIDTH-1:0] pc_next_fetch,
    output reg  [AWIDTH-1:0] instr_decode,
    output reg  [AWIDTH-1:0] pc_decode,
    output reg  [AWIDTH-1:0] pc_next_decode

);

    task reset;
    begin
        instr_decode    <= 0;
        pc_decode       <= 0;
        pc_next_decode  <= 0;
    end
    endtask

    // // Resets the register at time 0
    // initial reset;

    always @(posedge clk) begin
        // Flush_decode -> resetting the pipeline register fetch-decode
        if(!rst_n || flush_decode) reset;

        // Stall_decode_n   -> register updates based on input
        // !Stall_decode_n  -> register must not accept the input yet
        else if (stall_decode_n) begin
            instr_decode    <= instr_fetch;
            pc_decode       <= pc_fetch;
            pc_next_decode  <= pc_next_fetch;
        end
    end
    
endmodule
`endif