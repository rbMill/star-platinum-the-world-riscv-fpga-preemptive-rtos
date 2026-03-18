module divsqrt (
    input   logic           clk,
    input   logic           rst_n,
    input   logic           valid_i,
    input   logic [ 0: -53] opa_i,
    input   logic [ 0: -53] opb_i,
    input   logic [ 1: -10] approx_i,           // Approximate is in the format XX.XXXX_XXXX_XX
    input   logic [ 2:   0] ctrl_i,
    input   logic [ 3:   0] state_i,
    input   logic           isEqualDiv_i,
    input   logic           sign_i,
    output  logic [ 0: -55] out_o               // [0:-52] -> Mantissa , [-53:-55] -> GRS
);

    logic [1:-118] nmul_out;
    logic [1:-118] dmul_out;

    logic isSqrt;
    always_comb begin : ISSQRT
        isSqrt = ctrl_i[2] && ctrl_i[0];
    end

    logic isRem;
    always_comb begin : ISREM
        isRem = ~ctrl_i[2] && ctrl_i[0];
    end

    logic isIntDiv;
    always_comb begin : ISINTDIV
        isIntDiv = ~ctrl_i[2] && ~ctrl_i[0];
    end

    logic [11:0] approx_reg;
    always_ff @( posedge clk or negedge rst_n ) begin   : APPROX_REG
        if (~rst_n) begin
            approx_reg <= 0;
        end
        else if (state_i == 0 && valid_i) begin
            approx_reg <= approx_i;
        end
    end

    // logic isEqualDiv;
    // always_ff @( posedge clk or negedge rst_n ) begin
    //     if (~rst_n) begin
    //         isEqualDiv <= 0;
    //     end
    //     else if (state_i == 0 && valid_i) begin
    //         isEqualDiv <= isEqualDiv_i;
    //     end
    //     else begin
    //         isEqualDiv <= 0;
    //     end
    // end

    /**************************************************************************
                         START OF NUM_REG AND DEN_REG LOGIC
    **************************************************************************/

    logic [0:-59] nround_i;
    logic [0:-59] nround_o;
    logic         nround_incA;
    logic         nround_incB;

    always_comb begin
        if (isIntDiv || isRem) begin
            nround_i = {nmul_out[0:-35], 24'd0};
        end
        else begin
            nround_i = nmul_out[0:-59];
        end
    end

    always_comb begin
        nround_incA = ~&ctrl_i[2:1] && ((nmul_out[-36] && |nmul_out[-37:-118]) || (&nmul_out[-35:-36] && ~|nmul_out[-37:-118]));
    end

    always_comb begin
        nround_incB = &ctrl_i[2:1] && ((nmul_out[-60] && |nmul_out[-61:-118]) || (&nmul_out[-59:-60] && ~|nmul_out[-61:-118]));
    end

    incrementer num_inc (   .incrementA_i(nround_incA),
                            .incrementB_i(nround_incB),
                            .op_i(nround_i),
                            .out(nround_o));

    logic [0:-59] num_reg;
    logic [0:-59] nextnum_reg;
    always_ff @( posedge clk or negedge rst_n ) begin   : NUM_REG
        if (~rst_n) begin
            num_reg <= 0;
        end
        else begin
            num_reg <= nextnum_reg;
        end
    end

    always_comb begin   : NEXTNUM_REG
        if (isEqualDiv_i && state_i == 0 && valid_i) begin
            nextnum_reg = {1'b1, 59'd0};
        end
        else if (~isEqualDiv_i && state_i == 0 && valid_i) begin
            nextnum_reg = {opa_i, 6'd0};
        end
        else if (isSqrt) begin
            nextnum_reg = 0;        // Temporary
        end
        else if ((isRem || isIntDiv) && state_i == 4) begin         // For Remainder where Quotient (in NumReg) * Den is needed
            nextnum_reg = opa_i;                                    // For IntDiv where 2's Complemented Quotient Is needed
        end
        else if (isRem && state_i == 5) begin                       // For Remainder where Quotient (in NumReg) * Den is needed
            nextnum_reg = opa_i;                                    // For IntDiv where 2's Complemented Quotient Is needed
        end
        else begin
            nextnum_reg = nround_o;
        end
    end

    logic [0:-59] dround_i;
    logic [0:-59] dround_o;
    logic         dround_incA;
    logic         dround_incB;

    always_comb begin
        if (isIntDiv || isRem) begin
            dround_i = {dmul_out[0:-35], 24'd0};
        end
        else begin
            dround_i = dmul_out[0:-59];
        end
    end

    always_comb begin
        dround_incA = ~&ctrl_i[2:1] && ((dmul_out[-36] && |dmul_out[-37:-118]) || (&dmul_out[-35:-36] && ~|dmul_out[-37:-118]));
    end

    always_comb begin
        dround_incB = &ctrl_i[2:1] && ((dmul_out[-60] && |dmul_out[-61:-118]) || (&dmul_out[-59:-60] && ~|dmul_out[-61:-118]));
    end

    incrementer den_inc (   .incrementA_i(dround_incA),
                            .incrementB_i(dround_incB),
                            .op_i(dround_i),
                            .out(dround_o));

    logic [0:-59] den_reg;
    logic [0:-59] nextden_reg;
    always_ff @( posedge clk or negedge rst_n ) begin   : DEN_REG
        if (~rst_n) begin
            den_reg <= 0;
        end
        else begin
            den_reg <= nextden_reg;
        end
    end

    always_comb begin   : NEXTDEN_REG
        if (state_i == 0 && valid_i) begin
            nextden_reg = {opb_i, 6'd0};
        end
        else if (isSqrt) begin
            nextden_reg = 0;                        // Temporary
        end
        else if (isRem && state_i == 4) begin       // For Remainder where Quotient (in NumReg) * Den is needed
            nextden_reg = opb_i;
        end
        else if (isRem && state_i == 5) begin
            nextden_reg = dmul_out;
        end
        else begin
            nextden_reg = dround_o;
        end
    end
    /**************************************************************************
                          END OF NUM_REG AND DEN_REG LOGIC
    **************************************************************************/


    /**************************************************************************
                               START OF ADDSUB LOGIC
    **************************************************************************/

    logic fcomp_mode;
    logic [1:-59] fcomp_opa;
    logic [1:-59] fcomp_opb;
    logic [1:-59] fcomp_out;

    always_comb begin   : FPCOMP_INPUTS
        case (state_i)
            0: begin
                fcomp_mode= 0;
                fcomp_opa = 0;
                fcomp_opb = {approx_reg, 49'd0};
            end
            1   : begin
                if (isSqrt) begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
                end
                else begin                  // Multiply Initial Reciprocal to Num and Den ...
                    fcomp_mode= 0;          // ... to get n_o and d_o
                    fcomp_opa = 0;
                    fcomp_opb = {approx_reg, 49'd0}; // Fills XX.XXXXXXXXXX of the initial approximation for reciprocal and reciprocal sqrt
                end
            end
            2   : begin
                if (isSqrt) begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
                end
                else begin                  // Start of Iteration 1
                    fcomp_mode= 1;          
                    fcomp_opa = {1'b1, 60'd0};  // Fixed Point Equivalent of 2.0
                    fcomp_opb = den_reg;
                end 
            end
            3   : begin
                if (isSqrt) begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
                end
                else begin
                    fcomp_mode= 1;          
                    fcomp_opa = {1'b1, 60'd0};  // Fixed Point Equivalent of 2.0
                    fcomp_opb = den_reg;
                end 
            end
            4   : begin
                if (isSqrt) begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
                end
                else begin
                    fcomp_mode= 1;          
                    fcomp_opa = {1'b1, 60'd0};  // Fixed Point Equivalent of 2.0
                    fcomp_opb = den_reg;
                end 
            end
            5   : begin
                if (isSqrt) begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
                end
                else begin
                    fcomp_mode= sign_i && ctrl_i == 0;          // Output Complementer for INT32_DIV
                    fcomp_opa = 0;
                    fcomp_opb = num_reg;
                end 
            end
            6   : begin
                if (isSqrt) begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
                end
                else begin
                    fcomp_mode= 1;          
                    fcomp_opa = !sign_i ? num_reg : den_reg;  // If REM out is +, Numerator - (Quotient * Denominator stored in Den Reg)
                    fcomp_opb =  sign_i ? num_reg : den_reg;  // Else, (Quotient * Denominator stored in Den Reg) - Numerator
                end 
            end
            default: begin
                    fcomp_mode= 0;          // temporary
                    fcomp_opa = 0;
                    fcomp_opb = 0;
            end
        endcase
    end

    addsub #(61) fcomp (.mode_i(fcomp_mode),
                        .opa_i(fcomp_opa),
                        .opb_i(fcomp_opb),
                        .out(fcomp_out));

    /**************************************************************************
                                 END OF ADDSUB LOGIC
    **************************************************************************/


    /**************************************************************************
                       START OF NUMERATOR MULTIPLICATION LOGIC
    **************************************************************************/
    logic [1: -59] nmul_opa;
    always_comb begin   : NMUL_OPA
        if (isSqrt) begin
            nmul_opa = 0;                   // Temporary
        end
        else if ( isRem && state_i == 5 ) begin
            nmul_opa = den_reg;
        end
        else begin
            nmul_opa = fcomp_out;
        end
    end

    logic [0: -59] nmul_opb;
    always_comb begin   : NMUL_OPB
        if (isSqrt) begin
            nmul_opb = 0;                   // Temporary
        end
        else begin
            nmul_opb = num_reg;
        end
    end

    dadda61_60 nmul (  .opa_i(nmul_opa),
                    .opb_i(nmul_opb),
                    .prod_o(nmul_out)); 

    /**************************************************************************
                       END OF NUMERATOR MULTIPLICATION LOGIC
    **************************************************************************/


    /**************************************************************************
                       START OF DENOMINATOR MULTIPLICATION LOGIC
    **************************************************************************/
    logic [1: -59] dmul_opa;
    always_comb begin   : DMUL_OPA
        if (isSqrt) begin
            dmul_opa = 0;                   // Temporary
        end
        else begin
            dmul_opa = fcomp_out;
        end
    end

    logic [0: -59] dmul_opb;
    always_comb begin   : DMUL_OPB
        if (isSqrt) begin
            dmul_opb = 0;                   // Temporary
        end
        else begin
            dmul_opb = den_reg;
        end
    end

    dadda61_60 dmul (.opa_i(dmul_opa),
                    .opb_i(dmul_opb),
                    .prod_o(dmul_out)); 

    /**************************************************************************
                       END OF DENOMINATOR MULTIPLICATION LOGIC
    **************************************************************************/

    always_comb begin   : OUT_O
        if (isSqrt) begin
            out_o = {dmul_out[0:-58], |dmul_out[-59:-118]};
        end
        else if ((isIntDiv && state_i == 5) || (isRem && state_i == 6)) begin
            out_o = fcomp_out;
        end
        else if ((isIntDiv || isRem) && state_i == 4) begin
            out_o = num_reg[0-:54];
        end
        else begin
            out_o = num_reg;
        end
    end

endmodule