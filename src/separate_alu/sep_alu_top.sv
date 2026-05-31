import typedefs::*;

module sep_alu_top (
    input   logic        clk,
    input   logic        rst_n,
    input   logic        fpdisable_i,
    input   logic        valid_i,
    input   logic        ack_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [63:0] opc_i,
    input   logic [ 1:0] opgroup_i,
    input   logic [ 4:0] ctrl_i,
    input   logic [ 2:0] rm_i,
    input   logic [ 2:0] drm_i,
    output  logic [63:0] out_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);

    /****************************************************************************
                      START OF FLOATING POINT OPERATION DETECTION
    ****************************************************************************/

    logic fma_fpOps;
    always_comb begin
        fma_fpOps = (ctrl_i[2] && ~&ctrl_i[4:3]) || (ctrl_i[4:3] == 2'b10);
    end

    logic divsqrt_fpOps;
    always_comb begin
        divsqrt_fpOps = ctrl_i[2];
    end

    logic isMovIntToS;
    always_comb begin : MOV_INT_TO_S
        isMovIntToS = (opgroup_i == 3) & (ctrl_i == 5'b00011);
    end

    logic inputSingle;
    always_comb begin : SINGLE_INPUT_INSTRUCTIONS
        inputSingle = ((opgroup_i == 0) && ( (ctrl_i ==? 5'b0x10x) || (ctrl_i ==? 5'b100xx))) ||
                      ((opgroup_i == 1) && (  ctrl_i ==? 5'bxx10x)) ||
                      ((opgroup_i == 3) && ( (ctrl_i ==? 5'b001xx) || (ctrl_i ==? 5'b00x0x) || (ctrl_i ==? 5'b1xx00) || (ctrl_i ==? 5'bx0xx0) ));
    end

    logic outputSingle;
    always_comb begin : SINGLE_OUTPUT_INSTRUCTIONS
        outputSingle = ((opgroup_i == 0) && ( (ctrl_i ==? 5'b0x10x) || (ctrl_i ==? 5'b100xx))) ||
                       ((opgroup_i == 1) && (  ctrl_i ==? 5'bxx10x )) ||
                       ((opgroup_i == 3) && ( (ctrl_i ==? 5'b001xx) || (ctrl_i ==? 5'b10001) || (ctrl_i ==? 5'b11x10) || (ctrl_i ==? 5'bx01x0)));
    end

    /****************************************************************************
                       END OF FLOATING POINT OPERATION DETECTION
    ****************************************************************************/

    /****************************************************************************
                          START OF INTEGER OPERATION DETECTION
    ****************************************************************************/

    logic isIntAddSubComp;
    always_comb begin : IS_INT_ADDSUB_COMP
        isIntAddSubComp = ~|ctrl_i[4:2] | &ctrl_i[4:3];
    end
    
    logic isIntMul;
    always_comb begin : IS_INT_MUL
        isIntMul = ctrl_i[4:2] == 3'b010;
    end

    logic isIntDivRem;
    always_comb begin : IS_INT_DIV_REM
        isIntDivRem = ~ctrl_i[2];
    end

    /****************************************************************************
                           END OF INTEGER OPERATION DETECTION
    ****************************************************************************/

    logic [63:0] prep_opa;
    logic [63:0] prep_opb;
    logic [63:0] prep_opc;
    logic        prep_valid_i;
    always_comb begin
        if ( fpdisable_i && ((opgroup_i == 0 && fma_fpOps) || (opgroup_i == 1 && divsqrt_fpOps) || (opgroup_i == 3))) begin
            prep_opa        = 0;
            prep_opb        = 0;
            prep_opc        = 0;
            prep_valid_i    = 0;
        end
        else if (inputSingle) begin
            prep_opa        = (&opa_i[63:32]) ? {opa_i[31], 3'd0, opa_i[30:23], opa_i[22:0], 29'd0} : {1'b0, {12{1'b1}}, 51'd0};
            prep_opb        = (&opb_i[63:32]) ? {opb_i[31], 3'd0, opb_i[30:23], opb_i[22:0], 29'd0} : {1'b0, {12{1'b1}}, 51'd0};
            prep_opc        = (&opc_i[63:32]) ? {opc_i[31], 3'd0, opc_i[30:23], opc_i[22:0], 29'd0} : {1'b0, {12{1'b1}}, 51'd0};
            prep_valid_i    = valid_i;
        end
        else begin
            prep_opa        = opa_i;
            prep_opb        = opb_i;
            prep_opc        = opc_i;
            prep_valid_i    = valid_i;
        end
    end

    rm_t prep_rm;
    always_comb begin
        if (&rm_i) begin
            prep_rm = rm_t'(drm_i);
        end
        else begin
            prep_rm = rm_t'(rm_i);
        end
    end

    /****************************************************************************
                               START OF OPERATION GROUP 0
    ****************************************************************************/

    logic fma_valid_i;
    always_comb begin
        fma_valid_i = prep_valid_i & opgroup_i == 0 & fma_fpOps;
    end

    logic [63:0] fma_out;
    logic        fma_valid_o;
    logic        fma_of;
    logic        fma_uf;
    logic        fma_nx;
    logic        fma_nv;
    sfp_fma_top fma (.clk(clk),
                    .rst_n(rst_n),
                    .ack_i(ack_i),
                    .valid_i(fma_valid_i),
                    .opa_i(prep_opa),
                    .opb_i(prep_opb),
                    .opc_i(prep_opc),
                    .ctrl_i(ctrl_i),
                    .rm_i(prep_rm),
                    .out_o(fma_out),
                    .valid_o(fma_valid_o),
                    .of_o(fma_of),
                    .uf_o(fma_uf),
                    .nx_o(fma_nx),
                    .nv_o(fma_nv));

    logic [31:0] int_addsubcomp_out;
    sint_addsubcomp int_addsubcomp (
        .out_o(int_addsubcomp_out),
        .*
    );

    logic [31:0] int_mul_out;
    sint_mul int_mul (
        .out_o(int_mul_out),
        .*
    );

    /****************************************************************************
                                END OF OPERATION GROUP 0
    ****************************************************************************/


    /****************************************************************************
                               START OF OPERATION GROUP 1
    ****************************************************************************/

    logic divsqrt_valid_i;
    always_comb begin
        divsqrt_valid_i = prep_valid_i && opgroup_i == 1 && ctrl_i[2];
    end

    logic [63:0] divsqrt_out;
    logic        divsqrt_valid_o;
    logic [ 4:0] divsqrt_flags;
    sfp_divsqrt_top divsqrt (.clk(clk),
                         .rst_n(rst_n),
                         .ack_i(ack_i),
                         .valid_i(divsqrt_valid_i),
                         .opa_i(prep_opa),
                         .opb_i(prep_opb),
                         .ctrl_i(ctrl_i),
                         .rm_i(prep_rm),
                         .out_o(divsqrt_out),
                         .flags_o(divsqrt_flags),
                         .valid_o(divsqrt_valid_o)
                         );

    logic divrem_valid_i;
    always_comb begin : DIVREM_VALID_I
        divrem_valid_i = prep_valid_i && opgroup_i == 1 && ~ctrl_i[2];
    end

    logic [31:0] divrem_out;
    logic        divrem_valid_o;
    sint_divrem_top divrem (
        .valid_i(divrem_valid_i),
        .valid_o(divrem_valid_o),
        .out_o  (divrem_out),
        .*
    );

    /****************************************************************************
                                END OF OPERATION GROUP 1
    ****************************************************************************/

    logic [31:0] logicOp_out;
    logic_op logicOp (  .opa_i(prep_opa),
                        .opb_i(prep_opb),
                        .ctrl_i(ctrl_i),
                        .out(logicOp_out));


    /****************************************************************************
                               START OF OPERATION GROUP 3
    ****************************************************************************/
    logic [63:0] grp3_out;
    logic [ 4:0] grp3_flags;
    logic        grp3_valid_o;
    op_grp3 grp3 (  .clk(clk),
                    .rst_n(rst_n),
                    .opa_i(prep_opa),
                    .opb_i(prep_opb),
                    .ctrl_i(ctrl_i),
                    .rm_i(prep_rm),
                    .valid_i(prep_valid_i),
                    .ack_i(ack_i),
                    .out_o(grp3_out),
                    .flags_o(grp3_flags),
                    .valid_o(grp3_valid_o));

    /****************************************************************************
                                END OF OPERATION GROUP 3
    ****************************************************************************/


    /****************************************************************************
                                START OF OUTPUT STORAGE
    ****************************************************************************/

    logic        outputter_valid;
    logic [63:0] outputter_result;
    logic [ 4:0] outputter_flags;
    always_comb begin
        case (opgroup_i)
            0: begin
                if (isIntAddSubComp) begin                    
                    outputter_valid     = prep_valid_i;
                    outputter_result    = int_addsubcomp_out;
                    outputter_flags     = 0;    
                end
                else if (isIntMul) begin
                    outputter_valid     = prep_valid_i;
                    outputter_result    = int_mul_out;
                    outputter_flags     = 0;
                end
                else begin
                    outputter_valid     = fma_valid_o;
                    outputter_result    = fma_out;
                    outputter_flags     = {fma_nv, 1'b0, fma_of, fma_uf, fma_nx};    
                end
            end
            1: begin
                if (isIntDivRem) begin
                    outputter_valid     = divrem_valid_o;
                    outputter_result    = divrem_out;
                    outputter_flags     = 0;  
                end
                else begin                    
                    outputter_valid     = divsqrt_valid_o;
                    outputter_result    = divsqrt_out;
                    outputter_flags     = divsqrt_flags;    
                end
            end
            2: begin
                outputter_valid     = prep_valid_i;
                outputter_result    = {32'b0, logicOp_out};
                outputter_flags     = 0;    
            end
            3: begin
                outputter_valid     = grp3_valid_o;
                outputter_result    = grp3_out;
                outputter_flags     = grp3_flags;    
            end
            default: begin
                outputter_valid     = 0;
                outputter_result    = 0;
                outputter_flags     = 0;    
            end
        endcase
    end

    always_comb begin
        if (outputter_valid && outputSingle) begin
            out_o = {{32{1'b1}}, outputter_result[63], outputter_result[59:52], outputter_result[51 -: 23]};
        end
        else if (outputter_valid && isMovIntToS) begin
            out_o = {{32{1'b1}}, outputter_result[31:0]};
        end
        else if (outputter_valid && ~outputSingle) begin
            out_o = outputter_result;
        end
        else begin
            out_o = 0;
        end
    end

    always_comb begin
        if (outputter_valid) begin
            flags_o  = outputter_flags;
        end
        else begin
            flags_o  = 0;
        end
    end

    always_comb begin
        valid_o = outputter_valid;
    end

    /****************************************************************************
                                 END OF OUTPUT STORAGE
    ****************************************************************************/

endmodule