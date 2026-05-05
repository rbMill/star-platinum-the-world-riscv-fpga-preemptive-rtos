module addsub_valid_op (
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    output  logic        nan_out_o,
    output  logic        inf_out_o,
    output  logic        nv_o
);

    typedef enum logic [1:0] { 
        QNAN,
        SNAN,
        INF,
        NORM
    } fp_opcat_t;

    // LOGIC FOR OPA CATEGORY DETECTION
    fp_opcat_t fp_opa_cat;
    always_comb begin
        if ((ctrl_i[2:1] == 2'b11 && &opa_i[62:51]) || (ctrl_i[2:1] == 2'b10 && &opa_i[59:51])) begin
            fp_opa_cat = QNAN;
        end
        else if (((ctrl_i[2:1] == 2'b11 && &opa_i[62:52]) || (ctrl_i[2:1] == 2'b10 && &opa_i[59:52])) && ~opa_i[51] && |opa_i[50:0]) begin
            fp_opa_cat = SNAN;
        end
        else if (((ctrl_i[2:1] == 2'b11 && &opa_i[62:52]) || (ctrl_i[2:1] == 2'b10 && &opa_i[59:52])) && ~|opa_i[51:0]) begin
            fp_opa_cat = INF;
        end
        else begin
            fp_opa_cat = NORM;
        end
    end
    
    // LOGIC FOR OPA CATEGORY DETECTION
    fp_opcat_t fp_opb_cat;
    always_comb begin
        if ((ctrl_i[2:1] == 2'b11 && &opb_i[62:51]) || (ctrl_i[2:1] == 2'b10 && &opb_i[59:51])) begin
            fp_opb_cat = QNAN;
        end
        else if (((ctrl_i[2:1] == 2'b11 && &opb_i[62:52]) || (ctrl_i[2:1] == 2'b10 && &opb_i[59:52])) && ~opb_i[51] && |opb_i[50:0]) begin
            fp_opb_cat = SNAN;
        end
        else if (((ctrl_i[2:1] == 2'b11 && &opb_i[62:52]) || (ctrl_i[2:1] == 2'b10 && &opb_i[59:52])) && ~|opb_i[51:0]) begin
            fp_opb_cat = INF;
        end
        else begin
            fp_opb_cat = NORM;
        end
    end

    // LOGIC FOR NAN OUTPUT DUE TO INFINITIES
    logic inf_to_nan;
    always_comb begin
        inf_to_nan = ((fp_opa_cat == INF && fp_opb_cat == INF) && (((opa_i[63] ~^ opb_i[63]) && (ctrl_i[2] &&  ctrl_i[0])) || 
                                                                   ((opa_i[63]  ^ opb_i[63]) && (ctrl_i[2] && ~ctrl_i[0]))));
    end

    // LOGIC FOR GENERAL NAN OUTPUT
    always_comb begin
        nan_out_o = fp_opa_cat == QNAN || fp_opa_cat == SNAN || fp_opb_cat == QNAN || fp_opb_cat == SNAN || inf_to_nan;
    end

    // LOGIC FOR INF OUTPUT
    always_comb begin
        inf_out_o = (fp_opa_cat == INF || fp_opb_cat == INF);
    end

    // LOGIC FOR INVALID FLAG OUTPUT
    always_comb begin
        nv_o      = fp_opa_cat == SNAN || fp_opb_cat == SNAN || inf_to_nan;
    end

endmodule
