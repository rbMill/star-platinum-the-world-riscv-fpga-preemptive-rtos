`ifdef VERILATOR
    `include "src/alu_operators/normalizer.sv"
    `include "test/func_coverage/norm_cov.sv"
    `include "include/param.sv"
`endif 
/*

    FUNCTIONAL COVERAGE
    For Single and Double Precision 
    1.  Normal
    2.  Subnormal
    3.  Zero
    4.  Overflow
    5a. With Cin
    5b. Normal x With Cin
    5c. Subnormal x With Cin
    5d. Zero x With Cin
    6a. With GRS
    6b. Normal x With GRS
    6c. Subnormal x With GRS
    6d. Zero x With GRS

*/
import norm_cov::*;
import param::*;
module norm_test;

    logic                    isDouble;
    logic [            2:0]  grs_o;
    logic [            2:0]  x_grs_o;
    logic [ FULL_WIDTH-1:0]  unnormalized;
    logic [           51:0]  normalized;
    logic [           51:0]  x_normalized;
    logic [     EWIDTH  :0]  old_exp;
    logic [     EWIDTH-1:0]  new_exp;
    logic [     EWIDTH-1:0]  x_new_exp;

    logic [$clog2(FULL_WIDTH):0] lead1_pos;

    bit normal_i_cond  ;
    bit normal_o_cond  ;
    bit subnorm_i_cond ;
    bit subnorm_o_cond ;
    bit zero_i_cond    ;
    bit zero_o_cond    ;
    bit overf_i_cond   ;
    bit overf_o_cond   ;
    bit cin_cond       ;
    bit grs_i_cond     ;
    bit grs_o_cond     ;
    bit norm_cin_cond  ;
    bit sub_cin_cond   ;
    bit zero_cin_cond  ;
    bit norm_grs_i_cond;
    bit norm_grs_o_cond;
    bit sub_grs_i_cond ;
    bit sub_grs_o_cond ;
    bit zero_grs_i_cond;
    bit zero_grs_o_cond;

    normalizer #(FACTOR) norm ( .isDouble(isDouble),
                                .unnormalized(unnormalized),
                                .old_exp(old_exp),
                                .new_exp(new_exp),
                                .normalized(normalized),
                                .grs_o(grs_o));
    
    funccov_norm single_class = new();
    funccov_norm double_class = new();

    bit new_input;              // Used for coverpoint sampling

    initial begin

        int repeat_count = 0;

        do begin
            repeat (TESTNUM) begin
                // Randomizes Inputs
                void'(single_class.randomize());

                // Generates Inputs to Meet the Minimum Coverpoint Counts
                if ((single_class.subnormal_i < MIN_COVER || double_class.subnormal_i < MIN_COVER  || 
                     single_class.subnormal_o < MIN_COVER || double_class.subnormal_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(0), .isDouble(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.zero_i < MIN_COVER || double_class.zero_i < MIN_COVER  || 
                          single_class.zero_o < MIN_COVER || double_class.zero_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(), .isDouble(), 
                                                        .unnormalized_single(0), .unnormalized_double(0), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.overflow_i < MIN_COVER || double_class.overflow_i < MIN_COVER  || 
                          single_class.overflow_o < MIN_COVER || double_class.overflow_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(), .isDouble(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp($urandom_range(2**12-1, 1)), .grs_i());
                end
                else if ((single_class.sub_cin < MIN_COVER || double_class.sub_cin < MIN_COVER ) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(1), .isDouble(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.zero_cin < MIN_COVER || double_class.zero_cin < MIN_COVER ) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(1), .isDouble(), 
                                                        .unnormalized_single(0), .unnormalized_double(0), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.with_grs_i < MIN_COVER || double_class.with_grs_i < MIN_COVER  || 
                          single_class.with_grs_o < MIN_COVER || double_class.with_grs_o < MIN_COVER) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(), .isDouble(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(), .grs_i($urandom_range(1,7)));
                end
                else if ((single_class.sub_grs_i < MIN_COVER || double_class.sub_grs_i < MIN_COVER  || 
                          single_class.sub_grs_o < MIN_COVER || double_class.sub_grs_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(0), .isDouble(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(0), .grs_i($urandom_range(1,7)));
                end
                else if ((single_class.zero_grs_i < MIN_COVER || double_class.zero_grs_i < MIN_COVER  || 
                          single_class.zero_grs_o < MIN_COVER || double_class.zero_grs_o < MIN_COVER) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(0), .isDouble(), 
                                                        .unnormalized_single(0), .unnormalized_double(0), 
                                                        .old_exp(0), .grs_i($urandom_range(1,7)));
                end

                // Assigns the Generated Inputs to the Test Bench
                unnormalized    = single_class.unnormalized;
                old_exp         = single_class.old_exp;
                isDouble        = single_class.isDouble;

                // Gets the expected outputs given the inputs
                #1; GetExpected(unnormalized, old_exp, isDouble);
                #1;

                // Samples the Coverpoint Conditions
                normal_i_cond   = (isDouble && (single_class.old_exp inside {[1:2046]})) || (!isDouble && (single_class.old_exp inside {[1:254]}));
                normal_o_cond   = (isDouble && (new_exp inside {[1:2046]})) || (!isDouble && (new_exp inside {[1:254]}));
                subnorm_i_cond  = single_class.unnormalized_double > 0 && single_class.old_exp == 0;
                subnorm_o_cond  = normalized > 0 && new_exp == 0;
                zero_i_cond     = single_class.unnormalized_double == 0 && single_class.old_exp == 0;
                zero_o_cond     = normalized == 0 && new_exp == 0;
                overf_i_cond    = (isDouble && (single_class.old_exp >= 2047)) || (!isDouble && (single_class.old_exp >= 255));
                overf_o_cond    = (isDouble && (new_exp >= 2047)) || ((!isDouble && (new_exp >= 255)));
                cin_cond        = single_class.cin;
                grs_i_cond      = single_class.grs_i > 0;
                grs_o_cond      = grs_o > 0;
                norm_cin_cond   = cin_cond && normal_i_cond;
                sub_cin_cond    = cin_cond && subnorm_i_cond;
                zero_cin_cond   = cin_cond && zero_i_cond;
                norm_grs_i_cond = grs_i_cond && normal_i_cond;
                norm_grs_o_cond = grs_o_cond && normal_o_cond;
                sub_grs_i_cond  = grs_i_cond && subnorm_i_cond;
                sub_grs_o_cond  = grs_o_cond && subnorm_o_cond;
                zero_grs_i_cond = grs_i_cond && zero_i_cond;
                zero_grs_o_cond = grs_o_cond && zero_o_cond;

                if (isDouble) begin
                    double_class.sample(isDouble, old_exp, unnormalized, new_exp, normalized, grs_o);
                end
                else begin
                    single_class.sample(isDouble, old_exp, unnormalized, new_exp, normalized, grs_o);
                end

                // Trigger For Coverpoint Sampling
                #1;new_input    = 1;
                #1;new_input    = 0;

                // Checks for Error
                assert (( ((normalized == x_normalized) && isDouble) || ((normalized[51 -: 23] == x_normalized[51 -: 23]) && !isDouble) ) && 
                        (new_exp == x_new_exp) && 
                        (grs_o == x_grs_o)) begin
                    `ifdef PASS
                        $display("PASSED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized: %b", single_class.cin, norm.isDouble, single_class.grs_i, norm.old_exp, unnormalized); 
                        $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:   %b", single_class.cin, norm.isDouble, norm.grs_o, norm.new_exp, norm.normalized); 
                        $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:   %b", single_class.cin, isDouble, x_grs_o, x_new_exp,    x_normalized);  
                    `endif
                end
                else begin
                    `ifdef MUL
                        $display("\nLEAD1_POS = %b ZEROCOUNT = %b", lead1_pos, norm.zero_count);
                        $display("                                                    Prep_Unnormalized:  %h", norm.prep_unnormalized);
                        $display("                                                           Bshift_out:  %h", norm.bshift_out);
                        $display("FAILED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized:  %b", single_class.cin, single_class.isDouble, single_class.grs_i, single_class.old_exp, 
                                                                                                                    unnormalized);
                        $display("FUNCCOV Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized:  %b", norm.unnormalized[FULL_WIDTH-1], norm.isDouble, single_class.grs_i, norm.old_exp, 
                                                                                                                    unnormalized);
                        $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:    %b", single_class.cin, norm.isDouble, norm.grs_o, norm.new_exp, norm.normalized); 
                        $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:    %b", single_class.cin, isDouble, x_grs_o, x_new_exp,    x_normalized); 

                    `else
                        $display("\nLEAD1_POS = %b ZEROCOUNT = %b", lead1_pos, norm.zero_count);
                        $display("                                                    Prep_Unnormalized:  %b", norm.prep_unnormalized);
                        $display("                                                           Bshift_out:  %b", norm.bshift_out);
                        $display("FAILED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized:  %b", single_class.cin, norm.isDouble, single_class.grs_i, norm.old_exp, 
                                                                                                                    unnormalized);
                        $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:   %b", single_class.cin, norm.isDouble, norm.grs_o, norm.new_exp, norm.normalized); 
                        $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:   %b", single_class.cin, isDouble, x_grs_o, x_new_exp,    x_normalized);  
                    `endif
                    $error("TEST FAILED");
                end
            end

            repeat_count++;

            `ifdef PARTIAL_COV
                // Prints the Current Coverage
                $display("\n\nRepeat Count = %d", repeat_count);
                $display("COVERAGE: Single");
                single_class.print_cover();
                $display("\nCOVERAGE: Double");
                double_class.print_cover();
            `endif

        end
        while (single_class.checkcover(MIN_COVER) || double_class.checkcover(MIN_COVER));

            // Displays the Results
            $display("\n\nTEST PASSED (Repeat Count = %d)", repeat_count);
            $display("COVERAGE: Single");
            single_class.print_cover();
            $display("\nCOVERAGE: Double");
            double_class.print_cover();
            $finish;
    end

    // FUNCTIONAL COVERAGE
    // Double Precision
    d_normal_i    : cover property (@(posedge new_input) (isDouble && normal_i_cond   ));
    d_normal_o    : cover property (@(posedge new_input) (isDouble && normal_o_cond   ));
    d_subnorm_i   : cover property (@(posedge new_input) (isDouble && subnorm_i_cond  ));
    d_subnorm_o   : cover property (@(posedge new_input) (isDouble && subnorm_o_cond  ));
    d_zero_i      : cover property (@(posedge new_input) (isDouble && zero_i_cond     ));
    d_zero_o      : cover property (@(posedge new_input) (isDouble && zero_o_cond     ));
    d_overf_i     : cover property (@(posedge new_input) (isDouble && overf_i_cond    ));
    d_overf_o     : cover property (@(posedge new_input) (isDouble && overf_o_cond    ));
    d_cin         : cover property (@(posedge new_input)  isDouble && cin_cond         );
    d_grs_i       : cover property (@(posedge new_input) (isDouble && grs_i_cond      ));
    d_grs_o       : cover property (@(posedge new_input) (isDouble && grs_o_cond      ));
    d_norm_cin    : cover property (@(posedge new_input) (isDouble && norm_cin_cond   ));
    d_sub_cin     : cover property (@(posedge new_input) (isDouble && sub_cin_cond    ));
    d_zero_cin    : cover property (@(posedge new_input) (isDouble && zero_cin_cond   ));
    d_norm_grs_i  : cover property (@(posedge new_input) (isDouble && norm_grs_i_cond ));
    d_norm_grs_o  : cover property (@(posedge new_input) (isDouble && norm_grs_o_cond ));
    d_sub_grs_i   : cover property (@(posedge new_input) (isDouble && sub_grs_i_cond  ));
    d_sub_grs_o   : cover property (@(posedge new_input) (isDouble && sub_grs_o_cond  ));
    d_zero_grs_i  : cover property (@(posedge new_input) (isDouble && zero_grs_i_cond ));
    d_zero_grs_o  : cover property (@(posedge new_input) (isDouble && zero_grs_o_cond ));

    // Single Precision
    s_normal_i    : cover property (@(posedge new_input) (!isDouble && normal_i_cond   ));
    s_normal_o    : cover property (@(posedge new_input) (!isDouble && normal_o_cond   ));
    s_subnorm_i   : cover property (@(posedge new_input) (!isDouble && subnorm_i_cond  ));
    s_subnorm_o   : cover property (@(posedge new_input) (!isDouble && subnorm_o_cond  ));
    s_zero_i      : cover property (@(posedge new_input) (!isDouble && zero_i_cond     ));
    s_zero_o      : cover property (@(posedge new_input) (!isDouble && zero_o_cond     ));
    s_overf_i     : cover property (@(posedge new_input) (!isDouble && overf_i_cond    ));
    s_overf_o     : cover property (@(posedge new_input) (!isDouble && overf_o_cond    ));
    s_cin         : cover property (@(posedge new_input)  !isDouble && cin_cond         );
    s_grs_i       : cover property (@(posedge new_input) (!isDouble && grs_i_cond      ));
    s_grs_o       : cover property (@(posedge new_input) (!isDouble && grs_o_cond      ));
    s_norm_cin    : cover property (@(posedge new_input) (!isDouble && norm_cin_cond   ));
    s_sub_cin     : cover property (@(posedge new_input) (!isDouble && sub_cin_cond    ));
    s_zero_cin    : cover property (@(posedge new_input) (!isDouble && zero_cin_cond   ));
    s_norm_grs_i  : cover property (@(posedge new_input) (!isDouble && norm_grs_i_cond ));
    s_norm_grs_o  : cover property (@(posedge new_input) (!isDouble && norm_grs_o_cond ));
    s_sub_grs_i   : cover property (@(posedge new_input) (!isDouble && sub_grs_i_cond  ));
    s_sub_grs_o   : cover property (@(posedge new_input) (!isDouble && sub_grs_o_cond  ));
    s_zero_grs_i  : cover property (@(posedge new_input) (!isDouble && zero_grs_i_cond ));
    s_zero_grs_o  : cover property (@(posedge new_input) (!isDouble && zero_grs_o_cond ));
    

    task automatic GetExpected( logic [FULL_WIDTH-1:0] unnormalized, 
                                logic [      EWIDTH:0] old_exp,
                                logic isDouble);
        
        logic [FULL_WIDTH-2:0] norm;
        logic [ EFF_WIDTH-1:0] unnorm_grs;

        // OVERFLOW
        if ((isDouble && (old_exp >= 2047)) || (!isDouble && (old_exp >= 255))) begin
            x_normalized    = 0;
            x_new_exp       = {EWIDTH{1'b1}};
            x_grs_o         = 0;
        end
        
        else begin

            // WITH CIN
            if (unnormalized[FULL_WIDTH-1]) begin
                if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                    x_normalized    = 0;
                    x_new_exp       = {EWIDTH{1'b1}};             // Overflow
                    x_grs_o         = 0;
                end
                else begin
                    norm = unnormalized[FULL_WIDTH-1 : 1] << 1;
                    x_new_exp       = old_exp + 1;
                    if (isDouble) begin
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];
                        unnorm_grs      = {single_class.unnormalized_double, single_class.grs_i[2:1], 1'b0} >> 1;
                        x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-52 -: 2];
                        x_grs_o[0]      = |{single_class.grs_i[0], unnorm_grs[EFF_WIDTH-1-52-2:0]};
                    end
                    else begin
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];
                        unnorm_grs      = 0;
                        unnorm_grs[EFF_WIDTH-1 -: (SM_WIDTH+GRSWIDTH)] = {single_class.unnormalized_single, single_class.grs_i[2:1], 1'b0};
                        unnorm_grs      = unnorm_grs >> 1;
                        x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-23 -: 2];
                        x_grs_o[0]      = |{single_class.grs_i[0], unnorm_grs[EFF_WIDTH-1-23-2:0]};
                    end
                end
            end

            // NO CIN
            else begin

                // No Normalization
                if (unnormalized[FULL_WIDTH-2] || (old_exp == 0)) begin
                    x_new_exp       = old_exp;
                    x_normalized    = unnormalized[FULL_WIDTH-2-1 -: 52];
                    if (FACTOR == 1) begin
                        x_grs_o         = single_class.grs_i;
                    end
                    else begin
                        if (isDouble) begin
                            x_grs_o[2:1] = unnormalized[FULL_WIDTH-2-1-52 -: 2];
                            x_grs_o[  0] = |unnormalized[FULL_WIDTH-2-1-52-2 : 0];
                        end
                        else begin
                            x_grs_o[2:1] = unnormalized[FULL_WIDTH-2-1-23 -: 2];
                            x_grs_o[  0] = |unnormalized[FULL_WIDTH-2-1-23-2 : 0];                  
                        end
                    end
                end

                // Left Shift Normalization
                else begin
                    GetLead1Place(unnormalized[FULL_WIDTH-1:0], lead1_pos);
                    
                    if (!isDouble) begin
                        unnormalized[EFF_WIDTH - SM_WIDTH - GRSWIDTH] = 0;
                    end

                    // Normal Value
                    if (~&lead1_pos && (old_exp > lead1_pos)) begin

                        norm            = unnormalized[FULL_WIDTH-1 : 1] << (lead1_pos + 2);        // There is a + 2 to remove the two bits on the left of the point
                        x_new_exp       = old_exp - lead1_pos;
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];

                        if (isDouble) begin
                            unnorm_grs      = {single_class.unnormalized_double, single_class.grs_i[2:1], 1'b0} << lead1_pos;
                            x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-52 -: 2];
                            x_grs_o[0]      = |{single_class.grs_i[0],unnorm_grs[EFF_WIDTH-1-52-2 : 0]};
                        end
                        else begin
                            unnorm_grs      = 0;
                            unnorm_grs[EFF_WIDTH-1 -: (SM_WIDTH+GRSWIDTH)] = {single_class.unnormalized_single, single_class.grs_i[2:1], 1'b0};
                            unnorm_grs      = unnorm_grs << lead1_pos;                            
                            x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-23 -: 2];
                            x_grs_o[0]      = |{single_class.grs_i[0],unnorm_grs[EFF_WIDTH-1-23-2 : 0]};
                        end

                        // x_grs_o[2:1]    = single_class.grs_i[2:1] << lead1_pos;
                        // x_grs_o[0]      = single_class.grs_i[0];

                    end

                    // Subnormal
                    else if (~&lead1_pos && (old_exp <= lead1_pos)) begin
                        
                        norm            = unnormalized[FULL_WIDTH-1 : 1] << (old_exp + 2);
                        x_new_exp       = 0;
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];

                        if (isDouble) begin
                            unnorm_grs      = {single_class.unnormalized_double, single_class.grs_i[2:1], 1'b0} << old_exp;
                            x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-52 -: 2];
                            x_grs_o[0]      = |{single_class.grs_i[0],unnorm_grs[EFF_WIDTH-1-52-2 : 0]};
                        end
                        else begin
                            unnorm_grs      = 0;
                            unnorm_grs[EFF_WIDTH-1 -: (SM_WIDTH+GRSWIDTH)] = {single_class.unnormalized_single, single_class.grs_i[2:1], 1'b0};
                            unnorm_grs      = unnorm_grs << old_exp;                            
                            x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-23 -: 2];
                            x_grs_o[0]      = |{single_class.grs_i[0],unnorm_grs[EFF_WIDTH-1-23-2 : 0]};
                        end

                        // x_grs_o[2:1]    = single_class.grs_i[2:1] << old_exp;
                        // x_grs_o[0]      = single_class.grs_i[0];

                    end     

                    // Zero
                    else begin
                        x_new_exp       = 0;
                        x_normalized    = 0;
                        x_grs_o[2:1]    = 0;
                        x_grs_o[0]      = single_class.grs_i[0];
                    end

                end

            end
              

        end
    endtask

    // Gets the Position of the Leading 1
    task automatic GetLead1Place (input logic [FULL_WIDTH-1:0] in, output [$clog2(FULL_WIDTH):0] out);
        int count = 0;
        for (int i =  2; i < FULL_WIDTH ; i++) begin
            count++;

            if (in[(FULL_WIDTH-1)-i] == 1) begin
                break;
            end
        end
            
            out = (~|in) ? ({{($clog2(FULL_WIDTH)+1){1'b1}}, 1'b1}) : count;
    endtask

endmodule