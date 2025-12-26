`include "src/alu_operators/normalizer.sv"
`include "test/classes/func_cov.sv"

/*

    FUNCTIONAL COVERAGE
    For Single and Double Precision 
    1.  Normal
    2.  Subnormal
    3.  Zero
    4.  Overflow
    5.  With Cin
    6.  Subnormal x With Cin
    7.  Zero x With Cin
    8.  With GRS
    9.  Normal x With GRS
    10. Subnormal x With GRS
    11. Zero x With GRS

*/
import func_cov::*;
module norm_test;

    `ifdef MUL
        localparam FACTOR   = 2;
    `else
        localparam FACTOR   = 1;
    `endif
    localparam TESTNUM      = 2**15;
    localparam MIN_COVER    = 2**20;
    localparam MWIDTH       = 52*FACTOR;
    localparam SM_WIDTH     = 23*FACTOR;
    localparam EWIDTH       = 11;
    localparam GRSWIDTH     = 3;
    localparam EFF_WIDTH    = MWIDTH + GRSWIDTH;
    localparam FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH;

    logic                    funct7_0;
    logic [            2:0]  grs_o;
    logic [            2:0]  x_grs_o;
    logic [ FULL_WIDTH-1:0]  unnormalized;
    logic [           51:0]  normalized;
    logic [           51:0]  x_normalized;
    logic [     EWIDTH  :0]  old_exp;
    logic [     EWIDTH-1:0]  new_exp;
    logic [     EWIDTH-1:0]  x_new_exp;

    logic [$clog2(FULL_WIDTH):0] lead1_pos;

    normalizer #(FACTOR) norm ( .funct7_0(funct7_0),
                                .unnormalized(unnormalized),
                                .old_exp(old_exp),
                                .new_exp(new_exp),
                                .normalized(normalized),
                                .grs_o(grs_o));
    
    funct_coverage single_class = new();
    funct_coverage double_class = new();

    initial begin

        int repeat_count = 0;
        bit prio_funct7_0;

        do begin
            repeat (TESTNUM) begin
                // Randomizes Inputs
                void'(single_class.randomize());

                // Generates Inputs to Meet the Minimum Coverpoint Counts
                if ((single_class.subnormal_i < MIN_COVER || double_class.subnormal_i < MIN_COVER  || 
                     single_class.subnormal_o < MIN_COVER || double_class.subnormal_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(0), .funct7_0(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.zero_i < MIN_COVER || double_class.zero_i < MIN_COVER  || 
                          single_class.zero_o < MIN_COVER || double_class.zero_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(), .funct7_0(), 
                                                        .unnormalized_single(0), .unnormalized_double(0), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.overflow_i < MIN_COVER || double_class.overflow_i < MIN_COVER  || 
                          single_class.overflow_o < MIN_COVER || double_class.overflow_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(), .funct7_0(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp($urandom_range(2**12-1, 1)), .grs_i());
                end
                else if ((single_class.sub_cin < MIN_COVER || double_class.sub_cin < MIN_COVER ) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(1), .funct7_0(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.zero_cin < MIN_COVER || double_class.zero_cin < MIN_COVER ) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(1), .funct7_0(), 
                                                        .unnormalized_single(0), .unnormalized_double(0), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.with_grs_i < MIN_COVER || double_class.with_grs_i < MIN_COVER  || 
                          single_class.with_grs_o < MIN_COVER || double_class.with_grs_o < MIN_COVER) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(), .funct7_0(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(), .grs_i($urandom_range(1,7)));
                end
                else if ((single_class.sub_grs_i < MIN_COVER || double_class.sub_grs_i < MIN_COVER  || 
                          single_class.sub_grs_o < MIN_COVER || double_class.sub_grs_o < MIN_COVER) && repeat_count != 0) begin

                    single_class.custom_unnormalized(   .cin(0), .funct7_0(), 
                                                        .unnormalized_single(), .unnormalized_double(), 
                                                        .old_exp(0), .grs_i($urandom_range(1,7)));
                end
                else if ((single_class.zero_grs_i < MIN_COVER || double_class.zero_grs_i < MIN_COVER  || 
                          single_class.zero_grs_o < MIN_COVER || double_class.zero_grs_o < MIN_COVER) && repeat_count != 0) begin
                          
                    single_class.custom_unnormalized(   .cin(0), .funct7_0(), 
                                                        .unnormalized_single(0), .unnormalized_double(0), 
                                                        .old_exp(0), .grs_i($urandom_range(1,7)));
                end

                // Assigns the Generated Inputs to the Test Bench
                unnormalized    = single_class.unnormalized;
                old_exp         = single_class.old_exp;
                funct7_0        = single_class.funct7_0;

                // Gets the expected outputs given the inputs
                #1; GetExpected(unnormalized, old_exp, funct7_0);
                #1;

                // Samples the Coverpoints
                if (funct7_0) begin
                    double_class.sample(funct7_0, old_exp, unnormalized, new_exp, normalized, grs_o);
                end
                else begin
                    single_class.sample(funct7_0, old_exp, unnormalized, new_exp, normalized, grs_o);
                end

                #1;
                assert (( ((normalized == x_normalized) && funct7_0) || ((normalized[51 -: 23] == x_normalized[51 -: 23]) && !funct7_0) ) && 
                        (new_exp == x_new_exp) && 
                        (grs_o == x_grs_o)) begin
                    `ifdef PASS
                        $display("PASSED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized: %b", single_class.cin, norm.funct7_0, single_class.grs_i, norm.old_exp, unnormalized); 
                        $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:   %b", single_class.cin, norm.funct7_0, norm.grs_o, norm.new_exp, norm.normalized); 
                        $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:   %b", single_class.cin, funct7_0, x_grs_o, x_new_exp,    x_normalized);  
                    `endif
                end
                else begin
                    `ifdef MUL
                        $display("\nLEAD1_POS = %b ZEROCOUNT = %b", lead1_pos, norm.zero_count);
                        $display("                                                    Prep_Unnormalized:  %h", norm.prep_unnormalized);
                        $display("                                                           Bshift_out:  %h", norm.bshift_out);
                        $display("FAILED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized:  %b", single_class.cin, single_class.funct7_0, single_class.grs_i, single_class.old_exp, 
                                                                                                                    unnormalized);
                        $display("FUNCCOV Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized:  %b", norm.unnormalized[FULL_WIDTH-1], norm.funct7_0, single_class.grs_i, norm.old_exp, 
                                                                                                                    unnormalized);
                        $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:    %b", single_class.cin, norm.funct7_0, norm.grs_o, norm.new_exp, norm.normalized); 
                        $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:    %b", single_class.cin, funct7_0, x_grs_o, x_new_exp,    x_normalized); 

                    `else
                        $display("\nLEAD1_POS = %b ZEROCOUNT = %b", lead1_pos, norm.zero_count);
                        $display("                                                    Prep_Unnormalized:  %b", norm.prep_unnormalized);
                        $display("                                                           Bshift_out:  %b", norm.bshift_out);
                        $display("FAILED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized:  %b", single_class.cin, norm.funct7_0, single_class.grs_i, norm.old_exp, 
                                                                                                                    unnormalized);
                        $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:   %b", single_class.cin, norm.funct7_0, norm.grs_o, norm.new_exp, norm.normalized); 
                        $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:   %b", single_class.cin, funct7_0, x_grs_o, x_new_exp,    x_normalized);  
                    `endif
                    $finish; 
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
            $display("TEST PASSED (Repeat Count = %d)", repeat_count);
            $display("COVERAGE: Single");
            single_class.print_cover();
            $display("\nCOVERAGE: Double");
            double_class.print_cover();
            $finish;
    end

    task automatic GetExpected( logic [FULL_WIDTH-1:0] unnormalized, 
                                logic [      EWIDTH:0] old_exp,
                                logic funct7_0);
        
        logic [FULL_WIDTH-2:0] norm;
        logic [ EFF_WIDTH-1:0] unnorm_grs;

        // OVERFLOW
        if ((funct7_0 && (old_exp >= 2047)) || (!funct7_0 && (old_exp >= 255))) begin
            x_normalized    = 0;
            x_new_exp       = {EWIDTH{1'b1}};
            x_grs_o         = 0;
        end
        
        else begin

            // WITH CIN
            if (unnormalized[FULL_WIDTH-1]) begin
                if ((funct7_0 && (old_exp == 2046)) || (!funct7_0 && (old_exp == 254))) begin
                    x_normalized    = 0;
                    x_new_exp       = {EWIDTH{1'b1}};             // Overflow
                    x_grs_o         = 0;
                end
                else begin
                    norm = unnormalized[FULL_WIDTH-1 : 1] << 1;
                    x_new_exp       = old_exp + 1;
                    if (funct7_0) begin
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];
                        unnorm_grs      = {single_class.unnormalized_double, single_class.grs_i[2:1], 1'b0} >> 1;
                        x_grs_o[2:1]    = unnorm_grs[EFF_WIDTH-1-52 -: 2];
                        x_grs_o[0]      = |{single_class.grs_i[0], unnorm_grs[EFF_WIDTH-1-52-2:0]};

                        // $display("Unnormalized      %b", single_class.unnormalized);
                        // $display("Unnorm GRS          %b" ,unnorm_grs);
                        // $display("Unnormalized Double %b" ,single_class.unnormalized_double);
                        // $display("GRS                 %b" ,single_class.grs_i);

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
                        if (funct7_0) begin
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
                    
                    if (!funct7_0) begin
                        unnormalized[EFF_WIDTH - SM_WIDTH - GRSWIDTH] = 0;
                    end

                    // Normal Value
                    if (~&lead1_pos && (old_exp > lead1_pos)) begin

                        norm            = unnormalized[FULL_WIDTH-1 : 1] << (lead1_pos + 2);        // There is a + 2 to remove the two bits on the left of the point
                        x_new_exp       = old_exp - lead1_pos;
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];

                        if (funct7_0) begin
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

                        if (funct7_0) begin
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

    endtask //automatic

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