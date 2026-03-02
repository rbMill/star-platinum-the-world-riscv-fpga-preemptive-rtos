`ifdef VERILATOR
    `include "src/alu_operators/addsub.sv"
`endif

module fma_input_prep (
    input   logic [62:0] opa_i,
    input   logic [62:0] opb_i,
    input   logic [ 4:0] ctrl_i,
    output  logic [31:0] opa_o,
    output  logic [31:0] opb_o,
    output  logic        int_mulsign_o
);
    
    /***********************************************************************

                                ADDSUB 1 LOGIC

            If the operation involves floating point multiplication
                - expcalc_2scompa_o = ExpA + ExpB

            Else If the operation involves Integer AddSub / Integer Comparator
                - expcalc_2scompa_o = IntA +/- IntB

            Else
                - expcalc_2scompa_o = unsigned'(opa_i[31:0])

    ***********************************************************************/
    logic        get2s_comp_a;
    logic [31:0] expcalc_2scompa_a;
    logic [31:0] expcalc_2scompa_b;
    logic [32:0] expcalc_2scompa_o;

    always_comb begin
        if (ctrl_i[4:2] == 3'b010 && (~&ctrl_i[1:0])) begin
            get2s_comp_a = opa_i[31];
        end
        else if ((ctrl_i[4:3] == 2'b11) || ctrl_i == 5'b00001) begin
            get2s_comp_a = 1;
        end
        else begin
            get2s_comp_a = 0;
        end
    end

    always_comb begin
        if ((ctrl_i[4:2] == 3'b011) || ctrl_i[4:3] == 2'b10) begin
            expcalc_2scompa_a = ~|opa_i[62:52] && |opa_i[51:0] ? 1 : opa_i[62:52];               // For FP Mult or Mul-Add
            expcalc_2scompa_b = ~|opb_i[62:52] && |opb_i[51:0] ? 1 : opb_i[62:52];               // ExpA + ExpB
        end
        else if ((ctrl_i[4:2] == 3'd0) || ctrl_i[4:3] == 2'b11) begin
            expcalc_2scompa_a = opa_i[31:0];
            expcalc_2scompa_b = opb_i[31:0];
        end
        else begin
            expcalc_2scompa_a = 0;                          // For Integer
            expcalc_2scompa_b = opa_i[31:0];                // 0 +/- OpA
        end
    end

    addsub #(33) expcalc_2scompa (  .opa_i(expcalc_2scompa_a),
                                    .opb_i(expcalc_2scompa_b),
                                    .mode_i(get2s_comp_a),
                                    .out(expcalc_2scompa_o));

    // INTEGER COMPARATOR
    logic altb, aeqb, isSignedComp;
    always_comb begin
        isSignedComp = ~(&ctrl_i[4:3] && ctrl_i[0]); 
        altb         = (!isSignedComp && expcalc_2scompa_o[32]) || (opa_i[31] && expcalc_2scompa_o[32]) ||
                       (!opb_i[31] && expcalc_2scompa_o[32]) || (isSignedComp && opa_i[31] && !opb_i[31]);  // K-MAP was used
        aeqb         = ~|expcalc_2scompa_o;
    end

    logic int_comp_o;
    always_comb begin
        case (ctrl_i[2:0])
            0, 1: int_comp_o =  altb; 
            2, 3: int_comp_o = ~altb; 
            4   : int_comp_o =  aeqb;
            5   : int_comp_o = ~aeqb;
            default: int_comp_o = 0;
        endcase
    end

    /***********************************************************************

                                ADDSUB 2 LOGIC

            If the operation involves floating point multiplication
                - expcalc_2scompb_o = expcalc_2scompa_o - Bias

            Else
                - expcalc_2scompb_o = unsigned'(opb_i[31:0])

    ***********************************************************************/
    logic get2s_comp_b;
    logic [31:0] expcalc_2scompb_a;
    logic [31:0] expcalc_2scompb_b;
    logic [31:0] expcalc_2scompb_o;

    always_comb begin
        if (ctrl_i[4:1] == 4'b0100) begin
            get2s_comp_b = opb_i[31];
        end
        else if ((ctrl_i[4:2] == 3'b011) || ctrl_i[4:3] == 2'b10) begin
            get2s_comp_b = 1;
        end
        else begin
            get2s_comp_b = 0;
        end
    end

    always_comb begin
        if ((ctrl_i[4:2] == 3'b011) || ctrl_i[4:3] == 2'b10) begin
            expcalc_2scompb_a = expcalc_2scompa_o;                                          // For FP Mult or Mul-Add
            expcalc_2scompb_b = (ctrl_i[4:2] == 3'b101) || (&ctrl_i[2:1]) ? 1023 : 127;     // (ExpA + ExpB) - Bias
        end
        else begin
            expcalc_2scompb_a = 0;                          // For Integer
            expcalc_2scompb_b = opb_i[31:0];                // 0 +/- OpA
        end
    end

    addsub #(32) expcalc_2scompb (  .opa_i(expcalc_2scompb_a),
                                    .opb_i(expcalc_2scompb_b),
                                    .mode_i(get2s_comp_b),
                                    .out(expcalc_2scompb_o));
                                    

    /***********************************************************************

                                OUTPUT NOTE

            If the operation involves floating point multiplication
                - opa_o = ExpA + ExpB
                - opb_o = opa_o - Bias

            Else If the operation involves Integer AddSub
                - opa_o = expcalc_2scompa_o
                - opb_o = 0
            
            Else if the operation involves Integer Comparator
                - opa_o = int_comp_o
                - opb_o = 0

            Else
                - opa_o = unsigned'(opa_i[31:0])
                - opb_o = unsigned'(opb_i[31:0])

    ***********************************************************************/

    always_comb begin
        if (~|ctrl_i[4:2]) begin
            opa_o = expcalc_2scompa_o;
            opb_o = 0;
        end
        else if (&ctrl_i[4:3]) begin
            opa_o = int_comp_o;
            opb_o = 0;
        end
        else begin
            opa_o = expcalc_2scompa_o;
            opb_o = expcalc_2scompb_o;
        end
    end

    always_comb begin
        if (ctrl_i[3:0] == 4'b1010) begin
            int_mulsign_o = opa_i[31];               // For Int Mul High (S)(U)
        end
        else if (ctrl_i[3:0] == 4'b1011) begin
            int_mulsign_o = 0;                     // For Int Mul High (U)
        end
        else begin
            int_mulsign_o = opa_i[31] ^ opb_i[31];
        end
    end

endmodule