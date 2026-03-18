import typedefs::*;

module uni_divsqrt (
    input   logic        clk,
    input   logic        rst_n,
    input   logic        valid_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t         rm_i,
    output  logic [63:0] out_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);
    
    // Logic needed ahead of its use
    logic [0:-55] iterator_o;
    logic isDiv;
    logic norm_EqualDiv;

    /*********************************************************************************
                            START OF SPECIAL OPERATION CHECKER
    *********************************************************************************/

    logic [63:0] op_checker_result;
    logic        op_checker_isSpecial;
    logic        op_checker_isInvalidOp;
    logic        op_checker_intComp;
    logic        op_checker_nv;
    logic        op_checker_dz;
    divsqrt_special_op op_checker ( .valid_i(valid_i),
                                    .opa_i(opa_i),
                                    .opb_i(opb_i),
                                    .ctrl_i(ctrl_i),
                                    .result_o(op_checker_result),
                                    .isSpecial_o(op_checker_isSpecial),
                                    .isInvalidOp_o(op_checker_isInvalidOp),
                                    .intcomp_o(op_checker_intComp),
                                    .nv_o(op_checker_nv),
                                    .dz_o(op_checker_dz));

    logic fsm_SpecialOrInvalidOp;
    always_comb begin : IsSpecialOrInvalidOp
        fsm_SpecialOrInvalidOp = op_checker_isSpecial || op_checker_isInvalidOp;
    end

    /*********************************************************************************
                             END OF SPECIAL OPERATION CHECKER
    *********************************************************************************/


    /*********************************************************************************
                               START OF FINITE STATE MACHINE
    *********************************************************************************/
    logic [3:0] state;
    divsqrt_state fsm ( .clk(clk),
                        .rst_n(rst_n),
                        .valid_i(valid_i),
                        .isEqualDiv_i(norm_EqualDiv),
                        .isSpecialOrInvalidOp_i(fsm_SpecialOrInvalidOp),
                        .ctrl_i(ctrl_i),
                        .state_o(state),
                        .valid_o(valid_o));

    /*********************************************************************************
                                END OF FINITE STATE MACHINE
    *********************************************************************************/


    /*********************************************************************************
                                 START OF 2's COMPLEMENTER
    *********************************************************************************/
    
    logic compa;
    always_comb begin
        if (op_checker_isSpecial) begin
            compa = op_checker_intComp;
        end
        else begin
            compa = ~|ctrl_i[2:1] && opa_i[31];
        end
    end

    logic compb;
    always_comb begin
        compb = ~|ctrl_i[2:1] && opb_i[31];
    end

    logic [31:0] complement_ai;
    always_comb begin
        if (op_checker_isSpecial) begin
            complement_ai = op_checker_result;
        end
        else begin
            complement_ai = opa_i;
        end
    end

    logic [31:0] complemented_a;
    logic [31:0] complemented_b;
    divsqrt_complement complementer (   .opa_i(complement_ai),
                                        .opb_i(opb_i),
                                        .compa_i(compa),
                                        .compb_i(compb),
                                        .opa_o(complemented_a),
                                        .opb_o(complemented_b));

    /*********************************************************************************
                                  END OF 2's COMPLEMENTER
    *********************************************************************************/


    /*********************************************************************************
                                    START OF NORMALIZER
    *********************************************************************************/

    logic isInt;
    always_comb begin
        isInt = ~ctrl_i[2];
    end

    logic isDouble;
    always_comb begin
        isDouble = &ctrl_i[2:1];        
    end

    logic [2:0] expOp;
    always_comb begin
        if (state == 0 && valid_i) begin
            expOp = 1;
        end
        else if (isInt && state == 4) begin
            expOp = 7;
        end
        else if (~isInt && isDiv && state == 1) begin
            expOp = 2;
        end
        else if (~isInt && isDiv && state == 2 && ~isDouble) begin
            expOp = 3;
        end
        else if (~isInt && isDiv && state == 2 &&  isDouble) begin
            expOp = 4;
        end
        else if (~isInt && isDiv && state == 3) begin
            expOp = 5;
        end
        else if (~isInt && isDiv && state == 4 && ~isDouble) begin
            expOp = 6;
        end
        else if (~isInt && isDiv && state == 5 &&  isDouble) begin
            expOp = 6;
        end
        else begin
            expOp = 0;
        end
    end

    logic hbitA;
    logic hbitB;
    always_comb begin
        hbitA = |opa_i[62:52];
        hbitB = |opb_i[62:52];
    end

    logic [0:-53] norm_ai;
    logic [0:-53] norm_bi;
    always_comb begin
        if (state == 1) begin
            norm_ai = opa_i[60:52];
            norm_bi = opb_i[60:52];
        end
        else if (isInt && state == 4) begin
            norm_ai = iterator_o;
            norm_bi = complemented_b;
        end
        else begin
            norm_ai = {hbitA, opa_i[51:32], complemented_a};
            norm_bi = {hbitB, opb_i[51:32], complemented_b};
        end
    end

    logic [0:-53] norm_ao;
    logic [0:-53] norm_bo;
    logic [-1:-3] norm_grs;
    divsqrt_norm normalizer (   .clk(clk),
                                .rst_n(rst_n),
                                .opa_i(norm_ai),
                                .opb_i(norm_bi),
                                .rs_i(iterator_o[-54:-55]),
                                .isInt_i(isInt),
                                .isDouble_i(isDouble),
                                .expOp_i(expOp),
                                .norma_o(norm_ao),
                                .normb_o(norm_bo),
                                .grs_o(norm_grs),
                                .isEqualDiv_o(norm_EqualDiv)
                                );

    /*********************************************************************************
                                     END OF NORMALIZER
    *********************************************************************************/

    /*********************************************************************************
                                   START OF LOOKUP-TABLE
    *********************************************************************************/

    always_comb begin
        isDiv = ~(ctrl_i[2] && ctrl_i[0]);
    end

    logic [11:0] lut_approx;
    divsqrt_lut lut (   .index_i(norm_bo[-2 -: 8]),
                        .isDiv_i(isDiv),
                        .approx_o(lut_approx));

    /*********************************************************************************
                                    END OF LOOKUP-TABLE
    *********************************************************************************/
    

    /*********************************************************************************
                                START OF GOLDSCHMIDT ITERATOR
    *********************************************************************************/

    logic intsign;
    always_comb begin
        intsign = ((ctrl_i == 0) && (opa_i[31] ^ opb_i[31])) || (ctrl_i == 1 && opa_i[31]); 
    end

    logic isRem;
    always_comb begin : ISREM
        isRem = ~ctrl_i[2] && ctrl_i[0];
    end

    logic [0:-53] iterator_ai;
    always_comb begin
        if (state == 0 && valid_i && norm_EqualDiv && isRem) begin
            iterator_ai = 0;
        end
        else if (state == 0 && valid_i && norm_EqualDiv && isDiv) begin
            iterator_ai = {1'b1, 53'd0};
        end
        else begin
            iterator_ai = norm_ao;
        end
    end

    logic [0:-53] iterator_bi;
    always_comb begin
        if (state == 0 && valid_i && norm_EqualDiv && isRem) begin
            iterator_bi = 0;
        end
        else begin
            iterator_bi = norm_bo;
        end
    end

    divsqrt iterator (  .clk(clk),
                        .rst_n(rst_n),
                        .valid_i(valid_i),
                        .opa_i(iterator_ai),
                        .opb_i(iterator_bi),
                        .approx_i(lut_approx),
                        .ctrl_i(ctrl_i),
                        .state_i(state),
                        .isEqualDiv_i(norm_EqualDiv),
                        .sign_i(intsign),
                        .out_o(iterator_o));

    /*********************************************************************************
                                 END OF GOLDSCHMIDT ITERATOR
    *********************************************************************************/

    /*********************************************************************************
                                      START OF ROUNDER
    *********************************************************************************/
    
    logic fpsign;
    always_comb begin
        fpsign = opa_i[63] ^ opb_i[63];
    end

    logic [63:0] rounder_fp;
    logic [ 2:0] rounder_flags;
    rounder rounder (.sign_i(fpsign),
                     .isDouble_i(isDouble),
                     .rm_i(rm_i),
                     .grs_i(norm_grs),
                     .unrounded_i(norm_ao[-1:-52]),
                     .old_exp_i(norm_bo),
                     .fp_o(rounder_fp),
                     .of_o(rounder_flags[2]),
                     .uf_o(rounder_flags[1]),
                     .nx_o(rounder_flags[0]));

    /*********************************************************************************
                                       END OF ROUNDER
    *********************************************************************************/

    always_comb begin
        if (fsm_SpecialOrInvalidOp && valid_o) begin
            out_o = op_checker_result;
        end
        else if (ctrl_i == 3'b010 && valid_o) begin
            out_o = norm_ao;
        end
        else if (~ctrl_i[2] && valid_o) begin
            out_o = iterator_o;
        end
        else if (ctrl_i[2] && valid_o) begin
            out_o = rounder_fp;
        end
        else begin
            out_o = 0;
        end
    end

endmodule