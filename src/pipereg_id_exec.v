module pipereg_id_exec #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (

    // Register Control Signals
    input               clk,
    input               rst_n,
    input               flush_exec,

    // Control Unit Signals
    input               regwrite_decode,
    output reg          regwrite_exec,

    input       [1:0]   result_src_decode,
    output reg  [1:0]   result_src_exec,

    input               mem_write_decode,
    output reg          mem_write_exec,

    input       [1:0]   jump_decode,
    output reg  [1:0]   jump_exec,

    input               branch_decode,
    output reg          branch_exec,

    input               upper_imm_decode,
    output reg          upper_imm_exec,

    input       [3:0]   alu_ctrl_decode,
    output reg  [3:0]   alu_ctrl_exec,

    input               alu_src_decode,
    output reg          alu_src_exec,

    // Data and Address
    input       [DWIDTH-1:0]    rdata1_decode,
    output reg  [DWIDTH-1:0]    rdata1_exec,

    input       [DWIDTH-1:0]    rdata2_decode,
    output reg  [DWIDTH-1:0]    rdata2_exec,

    input       [AWIDTH-1:0]    pc_decode,
    output reg  [AWIDTH-1:0]    pc_exec,

    input       [       4:0]    rs1_decode,
    output reg  [       4:0]    rs1_exec,

    input       [       4:0]    rs2_decode,
    output reg  [       4:0]    rs2_exec,

    input       [       4:0]    rd_decode,
    output reg  [       4:0]    rd_exec,

    input       [DWIDTH-1:0]    imm_ext_decode,
    output reg  [DWIDTH-1:0]    imm_ext_exec,

    input       [AWIDTH-1:0]    pc_next_decode,
    output reg  [AWIDTH-1:0]    pc_next_exec

);
    
    task reset;
    begin
        regwrite_exec   <= 0;
        result_src_exec <= 0;
        mem_write_exec  <= 0;
        jump_exec       <= 0;
        branch_exec     <= 0;
        upper_imm_exec  <= 0;
        alu_ctrl_exec   <= 0;
        alu_src_exec    <= 0;
        rdata1_exec     <= 0;
        rdata2_exec     <= 0;
        pc_exec         <= 0;
        rs1_exec        <= 0;
        rs2_exec        <= 0;
        rd_exec         <= 0;
        imm_ext_exec    <= 0;
        pc_next_exec    <= 0;
    end
    endtask

    initial reset;

    always @(posedge clk) begin

        if(!rst_n || flush_exec) reset;

        else begin
            regwrite_exec   <= regwrite_decode;
            result_src_exec <= result_src_decode;
            mem_write_exec  <= mem_write_decode;
            jump_exec       <= jump_decode;
            branch_exec     <= branch_decode;
            upper_imm_exec  <= upper_imm_decode;
            alu_ctrl_exec   <= alu_ctrl_decode;
            alu_src_exec    <= alu_src_decode;
            rdata1_exec     <= rdata1_decode;
            rdata2_exec     <= rdata2_decode;
            pc_exec         <= pc_decode;
            rs1_exec        <= rs1_decode;
            rs2_exec        <= rs2_decode;
            rd_exec         <= rd_decode;
            imm_ext_exec    <= imm_ext_decode;
            pc_next_exec    <= pc_next_decode;            
        end
    end

endmodule