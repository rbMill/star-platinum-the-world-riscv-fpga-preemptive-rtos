module fma_valid_op (
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [63:0] opc_i,
    input   logic [ 4:0] ctrl_i,
    output  logic [63:0] out_o,
    output  logic        nv_o,
    output  logic        isSpecial_o
);

    typedef enum logic [1:0] { 
        QNAN,
        SNAN,
        INF,
        NORM
    } fp_opcat_t;

    typedef enum logic [2:0] { 
        ADD,
        SUB,
        MUL,
        MADD,
        MSUB,
        NMADD,
        NMSUB,
        NO_OP
    } fp_opmode_t;

    logic isDouble;
    always_comb begin
        isDouble = &ctrl_i[2:1] || (ctrl_i[4:2] == 3'b101);
    end

    fp_opcat_t fpa_cat;
    always_comb begin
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

    fp_opcat_t fpb_cat;
    always_comb begin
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

    fp_opcat_t fpc_cat;
    always_comb begin
        if ((isDouble && &opc_i[62:51]) || (~isDouble && &opc_i[59:51])) begin
            fpc_cat = QNAN;
        end
        else if ( (((isDouble && &opc_i[62:52]) || (~isDouble && &opc_i[59:52])) && ~|opc_i[51:0]) ) begin
            fpc_cat = INF;
        end
        else if ( (isDouble && &opc_i[62:52]) || (~isDouble && &opc_i[59:52]) ) begin
            fpc_cat = SNAN;
        end
        else begin
            fpc_cat = NORM;
        end
    end

    fp_opmode_t opMode;
    always_comb begin
        if ((ctrl_i[4:2] == 3'b001) && ~ctrl_i[0]) begin
            opMode = ADD;
        end
        else if ((ctrl_i[4:2] == 3'b001) && ctrl_i[0]) begin
            opMode = SUB;
        end
        else if (ctrl_i[4:2] == 3'b011) begin
            opMode = MUL;
        end
        else if ((ctrl_i[4:3] == 2'b10) && (ctrl_i[1:0] == 2'b00)) begin
            opMode = MADD;
        end
        else if ((ctrl_i[4:3] == 2'b10) && (ctrl_i[1:0] == 2'b01)) begin
            opMode = MSUB;
        end
        else if ((ctrl_i[4:3] == 2'b10) && (ctrl_i[1:0] == 2'b10)) begin
            opMode = NMADD;
        end
        else if ((ctrl_i[4:3] == 2'b10) && (ctrl_i[1:0] == 2'b11)) begin
            opMode = NMSUB;
        end
        else begin
            opMode = NO_OP;
        end
    end

    /************************************************

                      OUTPUT CATEGORY

                0 - CNAN with    NV
                1 - CNAN without NV
                2 - Exact Infinity
                3 - Normal Output

    ************************************************/
    logic allMAdd;
    always_comb begin
        allMAdd = opMode == MADD || opMode == MSUB || opMode == NMADD || opMode == NMSUB;
    end

    logic Inf_AorB;
    always_comb begin
        Inf_AorB = fpa_cat == INF || fpb_cat == INF;
    end
    
    logic SNAN_fromInf_AddSub;
    always_comb begin
        SNAN_fromInf_AddSub = (fpa_cat == INF && fpb_cat == INF) && ((opMode == ADD && (opa_i[63] ^ opb_i[63])) || (opMode == SUB && (opa_i[63] ~^ opb_i[63])));
    end

    logic SNAN_fromInf_Mul_MAdd;
    always_comb begin 
        SNAN_fromInf_Mul_MAdd = (opMode == MUL || allMAdd) && 
                                ((opa_i[62:0] == 0 && fpb_cat == INF) || (opb_i[62:0] == 0 && fpa_cat == INF));
    end

    logic SNAN_fromInf_MAdd;
    always_comb begin
        SNAN_fromInf_MAdd = (fpa_cat == INF || fpb_cat == INF) && fpc_cat == INF && allMAdd &&
                            (((opMode == MADD ) && ((opa_i[63]  ^ opb_i[63])  ^ opc_i[63])) || 
                             ((opMode == MSUB ) && ((opa_i[63]  ^ opb_i[63]) ~^ opc_i[63])) ||
                             ((opMode == NMADD) && ((opa_i[63] ~^ opb_i[63])  ^ opc_i[63])) ||
                             ((opMode == NMSUB) && ((opa_i[63] ~^ opb_i[63]) ~^ opc_i[63]))
                             );
    end

    logic Inf_fromInf_AddSub;
    always_comb begin
        Inf_fromInf_AddSub = (opMode == ADD || opMode == SUB) && Inf_AorB;
    end

    logic Inf_fromInf_Mul;
    always_comb begin
        Inf_fromInf_Mul = opMode == MUL && Inf_AorB;
    end

    logic Inf_fromInf_AorB_MAdd;
    always_comb begin
        Inf_fromInf_AorB_MAdd = allMAdd && (fpa_cat == INF || fpb_cat == INF);
    end

    logic Inf_ABC;
    always_comb begin
        Inf_ABC = (fpa_cat == INF && fpb_cat == INF && fpc_cat == INF);
    end

    logic PosInf_fromAllInf_MAdd;
    always_comb begin
        PosInf_fromAllInf_MAdd = (opa_i[63] ^ opb_i[63]) && 
                                 ( (~opc_i[63] && (opMode == NMADD || opMode == MSUB)) || 
                                   ( opc_i[63] && (opMode == NMSUB || opMode == MADD)) ); 
    end

    logic NegInf_fromAllInf_MAdd;
    always_comb begin
        NegInf_fromAllInf_MAdd = (opa_i[63] ~^ opb_i[63]) && 
                                 ( ( opc_i[63] && (opMode == NMADD || opMode == MSUB)) || 
                                   (~opc_i[63] && (opMode == NMSUB || opMode == MADD)) ); 
    end

    logic Inf_fromInfC;
    always_comb begin
        Inf_fromInfC = fpc_cat == INF && allMAdd;
    end

    logic [1:0] category;
    always_comb begin
        if (fpa_cat == SNAN || fpb_cat == SNAN || ((fpc_cat == SNAN) && allMAdd)) begin
            category = 0;
        end
        else if (fpa_cat == QNAN || fpb_cat == QNAN || ((fpc_cat == QNAN) && allMAdd)) begin
            category = 1;
        end
        else if ( SNAN_fromInf_AddSub || SNAN_fromInf_Mul_MAdd || SNAN_fromInf_MAdd || 
                 (Inf_ABC && allMAdd && ~(PosInf_fromAllInf_MAdd || NegInf_fromAllInf_MAdd))
                 ) begin
            category = 0;
        end
        else if (  Inf_fromInf_AddSub || Inf_fromInf_Mul || Inf_fromInf_AorB_MAdd || Inf_fromInfC || 
                  (Inf_ABC && (PosInf_fromAllInf_MAdd || NegInf_fromAllInf_MAdd))   ) begin
            category = 2;
        end
        else begin
            category = 3;
        end
    end

    logic invalid_op;
    always_comb begin
        invalid_op = (ctrl_i[4:1] == 4'b0001) || (ctrl_i[4:2] == 3'b011 && ctrl_i[0]) || &ctrl_i[4:1]; 
    end

    logic sign;
    always_comb begin
        if (Inf_fromInf_AddSub && fpa_cat == INF) begin
            sign = opa_i[63];
        end
        else if (Inf_fromInf_AddSub && fpb_cat == INF) begin
            sign = (opMode == SUB) ^ opb_i[63];
        end
        else if (Inf_fromInf_Mul) begin
            sign = opa_i[63] ^ opb_i[63];
        end
        else if (allMAdd && Inf_ABC && PosInf_fromAllInf_MAdd) begin
            sign =  (~opc_i[63] && opMode == MSUB) || ( opc_i[63] && opMode == MADD);
        end
        else if (allMAdd && Inf_ABC && NegInf_fromAllInf_MAdd) begin
            sign = ~((opc_i[63] && opMode == MSUB) || (~opc_i[63] && opMode == MADD));
        end
        else if (Inf_fromInf_AorB_MAdd) begin
            sign = (opMode == NMADD || opMode == NMSUB) ^ (opa_i[63] ^ opb_i[63]);
        end
        else if (Inf_fromInfC) begin
            sign = (opMode == MSUB || opMode == NMSUB) ^ opc_i[63];
        end
        else begin
            sign = 0;
        end
    end

    always_comb begin
        isSpecial_o = ((ctrl_i[4:3] == 2'b10) || ctrl_i[2]) && ((category != 3) || invalid_op);
    end

    always_comb begin
        if (category == 0 || category == 1) begin
            out_o = 64'h7FF8000000000000;           // Canonical NaN
        end
        else if (category == 2) begin
            out_o = {sign, 63'h7FF0000000000000};
        end
        else begin
            out_o = 0;
        end
    end

    always_comb begin
        nv_o = category == 0 || SNAN_fromInf_Mul_MAdd;
    end

endmodule