module uni_fpcomp #(
    parameter MWIDTH       = 52,
    parameter EWIDTH       = 11
)(
    input  logic [63:0] opa_i,
    input  logic [63:0] opb_i,
    input  logic [4:0]  ctrl_i,
    output logic [63:0] out_o,
    output logic        nv_o  
);

    // Precision detection
    logic isDouble, isMinMax;

    always_comb begin
        isMinMax = (ctrl_i[4:3] == 2'b10);
        case (ctrl_i[4:3])
            2'b00:   isDouble = 1'b0;
            2'b01:   isDouble = 1'b1;
            2'b10:   isDouble = ctrl_i[0]; 
            default: isDouble = 1'b0;
        endcase
    end


    // Comparator outputs
    logic gt, lt, eq;
    logic nv_comp;

    fp_comp #(MWIDTH, EWIDTH) comparator (
        .opA(opa_i),
        .opB(opb_i),
        .isDouble(isDouble),
        .gt(gt),
        .lt(lt),
        .eq(eq),
        .nv(nv_comp) 
    );

     // NaN detection
    logic isNaN_A, isNaN_B;
    always_comb begin
        if (isDouble) begin
            isNaN_A = (&opa_i[62:52]) && (|opa_i[51:0]);
            isNaN_B = (&opb_i[62:52]) && (|opb_i[51:0]);
        end else begin
            isNaN_A = (&opa_i[59:52]) && (|opa_i[51:29]);
            isNaN_B = (&opb_i[59:52]) && (|opb_i[51:29]);
        end
    end

    
    logic nv_final;

    // Min/Max Selection Logic
    logic [63:0] min_val, max_val;

    always_comb begin
        min_val   = opa_i;
        max_val   = opa_i;
        nv_final  = nv_comp;

        if (isNaN_A && isNaN_B) begin
                min_val = 64'h7FF8000000000000;
                max_val = min_val;
            end else if (isNaN_A) begin // A is NaN, B is number → propagate B
                min_val  = opb_i;
                max_val  = opb_i;
            end else if (isNaN_B) begin // B is NaN, A is number → propagate A
                min_val = opa_i; 
                max_val = opa_i;
            end else if (eq) begin
            if (opa_i[63] != opb_i[63]) begin
                min_val = (opa_i[63]) ? opa_i : opb_i;
                max_val = (opa_i[63]) ? opb_i : opa_i;
            end else begin
                min_val = opa_i;
                max_val = opa_i;
            end 
            end else begin
            min_val = lt ? opa_i : opb_i;
            max_val = gt ? opa_i : opb_i;
            end
    end
    

    // Output Mux
    always_comb begin
        unique case (ctrl_i[2:0])
            3'b010: begin // EQ
                if (isDouble) begin
                    out_o = eq ? 64'd1 : 64'd0;
                end else begin
                    out_o = 64'd0;
                    out_o[29] = eq;
                end
                    nv_o  = nv_comp;
            end
            3'b001: begin // LT
                if (isDouble) begin
                    out_o = lt ? 64'd1 : 64'd0;
                end else begin
                    out_o = 64'd0;
                    out_o[29] = lt;
                end
                    nv_o  = (isNaN_A | isNaN_B);
            end
            3'b000: begin // LE
                if (isDouble) begin
                    out_o = (lt || eq) ? 64'd1 : 64'd0;
                    nv_o  = (isNaN_A | isNaN_B);
                end else begin
                    out_o = 64'd0;
                    out_o[29] = (lt || eq);
                end
                    nv_o  = (isNaN_A | isNaN_B);
            end
            3'b100: begin // SP MIN 
                out_o = isMinMax ? min_val : opa_i;
                nv_o  = isMinMax ? nv_final : 1'b0;
            end
            3'b101: begin // DP MIN 
                out_o = isMinMax ? min_val : opa_i;
                nv_o  = isMinMax ? nv_final : 1'b0;
            end
            3'b110: begin // SP MAX 
                out_o = isMinMax ? max_val : opa_i;
                nv_o  = isMinMax ? nv_final : 1'b0;
            end
            3'b111: begin // DP MAX 
                out_o = isMinMax ? max_val : opa_i;
                nv_o  = isMinMax ? nv_final : 1'b0;
            end
            default: begin 
                out_o = opa_i;
                nv_o  = 1'b0;
            end
        endcase
    end

endmodule
