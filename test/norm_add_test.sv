`ifdef VERILATOR
    `include "src/alu_operators/norm_add.sv"
    `include "test/func_coverage/norm_cov.sv"
`endif 

/*

    FUNCTIONAL COVERAGE
    For Single and Double Precision 
    1. Normal
    2. Subnormal
    3. Zero
    4. Overflow
    5. With Cin
    6. Subnormal x With Cin
    7. Zero x With Cin

*/
import norm_cov::*;
module norm_test;

    localparam TESTNUM   = 2**15;
    localparam MIN_COVER = 2**10;
    localparam DWIDTH = 53;
    localparam MWIDTH = 52;
    localparam EWIDTH = 11;
    localparam FULL_WIDTH = 57;

    logic                    funct7_0;
    logic [            2:0]  grs_o;
    logic [            2:0]  x_grs_o;
    logic [ FULL_WIDTH-1:0]  unnormalized;
    logic [     MWIDTH-1:0]  normalized;
    logic [     MWIDTH-1:0]  x_normalized;
    logic [     EWIDTH-1:0]  old_exp;
    logic [     EWIDTH-1:0]  new_exp;
    logic [     EWIDTH-1:0]  x_new_exp;

    logic [$clog2(FULL_WIDTH):0] lead1_pos;


    norm_add norm ( .funct7_0(funct7_0),
                    .unnormalized(unnormalized),
                    .old_exp(old_exp),
                    .new_exp(new_exp),
                    .normalized(normalized),
                    .grs_o(grs_o));
    
    funct_coverage single_class = new();
    funct_coverage double_class = new();

    initial begin

        int repeat_count = 0;

        do begin
            repeat (TESTNUM) begin
                // Randomizes Inputs
                void'(single_class.randomize());

                // Generates Inputs to Meet the Minimum Coverpoint Counts
                if ((single_class.subnormal_i < MIN_COVER || double_class.subnormal_i < MIN_COVER  || 
                     single_class.subnormal_o < MIN_COVER || double_class.subnormal_o < MIN_COVER) && repeat_count != 0) begin
                     single_class.custom_unnormalized(  .cin(), .funct7_0(), 
                                                        .unnorm_single(), .unnorm_double(), 
                                                        .old_exp(0), .grs_i());
                end
                else if ((single_class.zero_i < MIN_COVER || double_class.zero_i < MIN_COVER  || 
                          single_class.zero_o < MIN_COVER || double_class.zero_o < MIN_COVER) && repeat_count != 0) begin
                          single_class.custom_unnormalized( .cin(), .funct7_0(), 
                                                            .unnorm_single(0), .unnorm_double(0), 
                                                            .old_exp(0), .grs_i());
                end
                else if ((single_class.overflow_i < MIN_COVER || double_class.overflow_i < MIN_COVER  || 
                          single_class.overflow_o < MIN_COVER || double_class.overflow_o < MIN_COVER) && repeat_count != 0) begin
                          single_class.custom_unnormalized( .cin(), .funct7_0(), 
                                                            .unnorm_single(), .unnorm_double(), 
                                                            .old_exp($urandom_range(255, 2**11-1)), .grs_i());
                end
                else if ((single_class.sub_cin < MIN_COVER || double_class.sub_cin < MIN_COVER ) && repeat_count != 0) begin
                          single_class.custom_unnormalized( .cin(1), .funct7_0(), 
                                                            .unnorm_single(), .unnorm_double(), 
                                                            .old_exp(0), .grs_i());
                end
                else if ((single_class.sub_cin < MIN_COVER || double_class.sub_cin < MIN_COVER ) && repeat_count != 0) begin
                          single_class.custom_unnormalized( .cin(1), .funct7_0(), 
                                                            .unnorm_single(0), .unnorm_double(0), 
                                                            .old_exp(0), .grs_i());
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
                    double_class.sample(funct7_0, old_exp, unnormalized, new_exp, normalized);
                end
                else begin
                    single_class.sample(funct7_0, old_exp, unnormalized, new_exp, normalized);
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
                    $display("\nLEAD1_POS = %b ZEROCOUNT = %b", lead1_pos, norm.zero_count);
                    $display("                                                    Prep_Unnormalized:  %b_%b _%b", norm.prep_unnormalized[54:31], norm.prep_unnormalized[30:29], norm.prep_unnormalized[28:0]);
                    $display("                                                           Bshift_out:  %b_%b _%b", norm.bshift_out[54:31], norm.bshift_out[30:29], norm.bshift_out[28:0]);
                    $display("FAILED: Cin: %b , Funct7: %b , i_GRS: %b, Old Exp: %4d , Unnormalized: %b_%b_%b", single_class.cin, norm.funct7_0, single_class.grs_i, norm.old_exp, 
                                                                                                                unnormalized[56:32],unnormalized[31:29], unnormalized[28:0]); 
                    $display("        Cin: %b , Funct7: %b , o_GRS: %b, New Exp: %4d ,   Normalized:   %b", single_class.cin, norm.funct7_0, norm.grs_o, norm.new_exp, norm.normalized); 
                    $display("        Cin: %b , Funct7: %b , X_GRS: %b,   X_Exp: %4d , X_Normalized:   %b", single_class.cin, funct7_0, x_grs_o, x_new_exp,    x_normalized);  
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
            $display("TEST PASSED (Repeat Count = %d)", repeat_count);
            $display("COVERAGE: Single");
            single_class.print_cover();
            $display("\nCOVERAGE: Double");
            double_class.print_cover();
            $finish;
    end

    task automatic GetExpected( logic [FULL_WIDTH-1:0] unnormalized, 
                                logic [  EWIDTH-1:0] old_exp,
                                logic funct7_0);
        
        logic [FULL_WIDTH-2:0] norm;

        // OVERFLOW
        if ((funct7_0 && (old_exp == EWIDTH'(2047))) || (!funct7_0 && (old_exp >= EWIDTH'(255)))) begin
            x_normalized    = MWIDTH'(0);
            x_new_exp       = {EWIDTH{1'b1}};
            x_grs_o         = 0;
        end
        
        else begin

            // WITH CIN
            if (unnormalized[FULL_WIDTH-1]) begin
                if ((funct7_0 && (old_exp == EWIDTH'(2046))) || (!funct7_0 && (old_exp == EWIDTH'(254)))) begin
                    x_normalized    = MWIDTH'(0);
                    x_new_exp       = {EWIDTH{1'b1}};             // Overflow
                    x_grs_o         = 0;
                end
                else begin
                    norm = unnormalized[FULL_WIDTH-1 : 1] << 1;
                    x_new_exp       = old_exp + 1;
                    x_grs_o[0]      = |single_class.grs_i[1:0];
                    if (funct7_0) begin
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];
                        x_grs_o[2:1]    = {single_class.unnormalized_double[0],single_class.grs_i[2]};
                    end
                    else begin
                        x_normalized    = {norm[FULL_WIDTH-2 -: 23], 29'd0};
                        x_grs_o[2:1]    = {single_class.unnormalized_single[0],single_class.grs_i[2]};
                    end
                end
            end

            // NO CIN
            else begin

                // No Normalization
                if (unnormalized[FULL_WIDTH-2] || (old_exp == 0)) begin
                    x_new_exp       = old_exp;
                    x_normalized    = unnormalized[FULL_WIDTH-2-1 -: 52];
                    x_grs_o         = single_class.grs_i;
                end

                // Left Shift Normalization
                else begin
                    GetLead1Place(unnormalized[FULL_WIDTH-1:0], lead1_pos);
                    
                    if (!funct7_0) begin
                        unnormalized[29] = 0;
                    end

                    // Normal Value
                    if (~&lead1_pos && (old_exp > lead1_pos)) begin

                        norm            = unnormalized[FULL_WIDTH-1 : 1] << (lead1_pos + 2);        // There is a + 2 to remove the two bits on the left of the point
                        x_new_exp       = old_exp - lead1_pos;
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];
                        x_grs_o[2:1]    = single_class.grs_i[2:1] << lead1_pos;
                        x_grs_o[0]      = single_class.grs_i[0];

                    end

                    // Subnormal
                    else if (~&lead1_pos && (old_exp <= lead1_pos)) begin
                        
                        norm            = unnormalized[FULL_WIDTH-1 : 1] << (old_exp + 2);
                        x_new_exp       = 0;
                        x_normalized    = norm[FULL_WIDTH-2 -: 52];
                        x_grs_o[2:1]    = single_class.grs_i[2:1] << old_exp;
                        x_grs_o[0]      = single_class.grs_i[0];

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