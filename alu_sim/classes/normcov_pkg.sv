import params::*;
import cov_cat_pkg::*;

package normcov_pkg;
    
    class normcov extends cov_cat;

        bit [1:0] number_of_inputs;
        bit [2:0] datatype;

        int int_cov_arr1  [][];
        int int_cov_arr2  [][][];
        int fp_cov_arr1   [][];
        int fp_cov_arr2   [][][];
        int fp_cov_arr3   [][][][];

        int notNaNBoxed;

        int int_opa_cat;
        int int_opb_cat;

        int fp_expa_cat;
        int fp_expb_cat;
        int fp_expc_cat;
        int fp_manta_cat;
        int fp_mantb_cat;
        int fp_mantc_cat;

        int zerocov_counter;
        int totalcov_counter;

        int undefined_datatype;

        function new( input bit [1:0] number_of_inputs, input bit [2:0] datatype );

            this.number_of_inputs   = number_of_inputs;
            this.datatype           = datatype;

            if (datatype[0]) begin

                case (number_of_inputs)
                    1: begin
                        int_cov_arr1 = new[5];
                        foreach(int_cov_arr1[rm]) int_cov_arr1[rm] = new[INT_OPA_CAT];
                        end  
                    2:  begin
                        int_cov_arr2 = new[5];
                        foreach(int_cov_arr2[rm]) int_cov_arr2[rm] = new[INT_OPA_CAT];
                        foreach(int_cov_arr2[rm, opa_cat]) int_cov_arr2[rm][opa_cat] = new[INT_OPB_CAT];
                        end  
                    default: $error("\n\nINVALID NUMBER OF INPUTS FOR INTEGER: %0d INPUTS", number_of_inputs);
                endcase

            end

            else if (datatype[1] ^ datatype[2]) begin

                case (number_of_inputs)
                    1: begin
                        fp_cov_arr1 = new[5];
                        foreach(fp_cov_arr1[rm]) fp_cov_arr1[rm] = new[FP32_OPA_CAT];
                        end  
                    2:  begin
                        fp_cov_arr2 = new[5];
                        foreach(fp_cov_arr2[rm]) fp_cov_arr2[rm] = new[FP32_OPA_CAT];
                        foreach(fp_cov_arr2[rm, opa_cat]) fp_cov_arr2[rm][opa_cat] = new[FP32_OPB_CAT];
                        end  
                    3:  begin
                        fp_cov_arr3 = new[5];
                        foreach(fp_cov_arr3[rm]) fp_cov_arr3[rm] = new[FP32_OPA_CAT];
                        foreach(fp_cov_arr3[rm, opa_cat]) fp_cov_arr3[rm][opa_cat] = new[FP32_OPB_CAT];
                        foreach(fp_cov_arr3[rm, opa_cat, opb_cat]) fp_cov_arr3[rm][opa_cat][opb_cat] = new[FP32_OPC_CAT];
                        end  
                    default: $error("\n\nINVALID NUMBER OF INPUTS FOR INTEGER: %0d INPUTS", number_of_inputs);
                endcase

            end

            else begin
                $error("\n\nINVALID DATATYPE: %0d", datatype);
            end

        endfunction //new()

        function void CheckNotNaNBox (bit [6:0] ctrl, longint opa, longint opb, longint opc);
            
            case (ctrl) inside
                [27:30]         : notNaNBoxed += (~&opa[63:32] | ~&opb[63:32] | ~&opc[63:32]);
                [31:34], [36:43]: notNaNBoxed += (~&opa[63:32] | ~&opb[63:32]);
                default         : notNaNBoxed +=  ~&opa[63:32];
            endcase
            
        endfunction

        function bit Sample(input bit [63:0] opa, input bit [63:0] opb, input bit [63:0] opc, 
                            input bit [ 2:0] rm , input bit [ 2:0] drm);

            int fp_opa_cat;
            int fp_opb_cat;
            int fp_opc_cat;

            bit [2:0] correct_rm = rm == 3'b111 ? drm : rm;

            Categorize(opa, opb, opc);

            fp_opa_cat = (fp_expa_cat * (FP32_MANTA_CAT-1)) + (fp_manta_cat);
            fp_opb_cat = (fp_expb_cat * (FP32_MANTB_CAT-1)) + (fp_mantb_cat);
            fp_opc_cat = (fp_expc_cat * (FP32_MANTC_CAT-1)) + (fp_mantc_cat);
            
            if (datatype[0]) begin
                if (number_of_inputs == 1) begin
                    int_cov_arr1[rm][int_opa_cat]++;
                end
                else begin
                    int_cov_arr2[rm][int_opa_cat][int_opb_cat]++;
                end
            end

            else if (datatype[1] ^ datatype[2]) begin
                if (number_of_inputs == 1) begin
                    fp_cov_arr1[correct_rm][fp_opa_cat]++;
                end 
                else if (number_of_inputs == 2) begin
                    fp_cov_arr2[correct_rm][fp_opa_cat][fp_opb_cat]++;
                end
                else begin
                    fp_cov_arr3[correct_rm][fp_opa_cat][fp_opb_cat][fp_opc_cat]++;
                end
            end

            else begin
                $error("\n\nINVALID DATATYPE: %0d", datatype);
            end

            return 1;

        endfunction

        function void Categorize(input bit [63:0] opa, input bit [63:0] opb, input bit [63:0] opc);
            
            // $display(int_opa_cat);

            case (datatype)
                3'b001: begin   // INT
                    int_opa_cat = GetIntCategory(opa[31:0]);
                    int_opb_cat = GetIntCategory(opb[31:0]);
                end
                3'b010: begin   // FP32
                    fp_expa_cat  = GetExpCategory(opa[23 +: 8], 0);
                    fp_expb_cat  = GetExpCategory(opb[23 +: 8], 0);
                    fp_expc_cat  = GetExpCategory(opc[23 +: 8], 0);
                    fp_manta_cat = GetMantCategory(opa[22 : 0], 0);
                    fp_mantb_cat = GetMantCategory(opb[22 : 0], 0);
                    fp_mantc_cat = GetMantCategory(opc[22 : 0], 0);
                end
                3'b100: begin
                    fp_expa_cat  = GetExpCategory(opa[52 +: 11], 1);
                    fp_expb_cat  = GetExpCategory(opb[52 +: 11], 1);
                    fp_expc_cat  = GetExpCategory(opc[52 +: 11], 1);
                    fp_manta_cat = GetMantCategory(opa[51 : 0], 1);
                    fp_mantb_cat = GetMantCategory(opb[51 : 0], 1);
                    fp_mantc_cat = GetMantCategory(opc[51 : 0], 1);
                end
                default: begin
                    int_opa_cat  = INT_OPA_CAT-1;
                    int_opb_cat  = INT_OPB_CAT-1;
                    fp_expa_cat  = FP32_EXPA_CAT-1;
                    fp_expb_cat  = FP32_EXPA_CAT-1;
                    fp_expc_cat  = FP32_EXPA_CAT-1;
                    fp_manta_cat = FP32_MANTA_CAT-1;
                    fp_mantb_cat = FP32_MANTA_CAT-1;
                    fp_mantc_cat = FP32_MANTA_CAT-1;
                end
            endcase

        endfunction

        function void PrintCoverage(input int min_cover = 5);
            
            if (datatype[0]) begin
                PrintIntCov(min_cover);
            end

            else if (datatype[1]) begin
                $display("\n Not NaN-Boxed Inputs = %0d\n", notNaNBoxed);
                PrintFPCov(min_cover);
            end

            else begin
                PrintFPCov(min_cover);
            end

            PrintCoverageSummary();

        endfunction

        function void PrintIntCov(input int min_cover = 10);
            
            bit isNotCovered;

            zerocov_counter = 0;
            totalcov_counter = 0;

            $display("\nFUNCTIONAL COVERAGE\n");
            
            for ( int rm = 0 ; rm <= 3'b100 ; rm++ ) begin
                $display("RM MODE %0d", rm);
                for ( int opa_cat = 0; opa_cat < INT_OPA_CAT - 1 ; opa_cat++ ) begin
                    
                    if (number_of_inputs == 1) begin
                        isNotCovered = int_cov_arr1[rm][opa_cat] < min_cover;
                        $display("\tGroup %0dA = %-6d   %s", opa_cat, int_cov_arr1[rm][opa_cat], (isNotCovered ? "NOT COVERED" : ""));
                        zerocov_counter += isNotCovered;
                        totalcov_counter++;
                    end

                    else begin
                        $display("\tGroup %0dA", opa_cat);
                        for (int opb_cat = 0; opb_cat < INT_OPA_CAT - 1 ; opb_cat++ ) begin
                            isNotCovered = int_cov_arr2[rm][opa_cat][opb_cat] < min_cover;
                            $display("\t\tGroup %0dB = %-6d   %s", opb_cat, int_cov_arr2[rm][opa_cat][opb_cat], (isNotCovered ? "NOT COVERED" : ""));
                            zerocov_counter += isNotCovered;
                            totalcov_counter++;
                        end
                    end

                end
            end
            
        endfunction

        function void PrintFPCov(input int min_cover = 5);

            bit isNotCovered;

            zerocov_counter = 0;
            totalcov_counter = 0;

            $display("\nFUNCTIONAL COVERAGE\n");

            for ( int rm = 0 ; rm <= 3'b100 ; rm++ ) begin
                $display("RM MODE %0d", rm);

                for ( int fp_opa_cat = 0; fp_opa_cat < (FP32_OPA_CAT - 1) ; fp_opa_cat++ ) begin

                    if (number_of_inputs == 1) begin
                        isNotCovered = fp_cov_arr1[rm][fp_opa_cat] < min_cover;
                        $display("\tGroup %0dA = %-6d   %s", fp_opa_cat, fp_cov_arr1[rm][fp_opa_cat], (isNotCovered ? "NOT COVERED" : ""));
                        zerocov_counter += isNotCovered;
                        totalcov_counter++;
                    end

                    else begin
                        $display("\tGroup %0dA", fp_opa_cat);
                        for ( int fp_opb_cat = 0; fp_opb_cat < (FP32_OPB_CAT - 1) ; fp_opb_cat++ ) begin
                            
                            if (number_of_inputs == 2) begin
                                isNotCovered = fp_cov_arr2[rm][fp_opa_cat][fp_opb_cat] < min_cover;
                                $display("\t\tGroup %0dB = %-6d   %s", fp_opb_cat, fp_cov_arr2[rm][fp_opa_cat][fp_opb_cat], (isNotCovered ? "NOT COVERED" : ""));
                                zerocov_counter += isNotCovered;
                                totalcov_counter++;
                            end

                            else begin
                                $display("\t\tGroup %0dB", fp_opb_cat);
                                for ( int fp_opc_cat = 0; fp_opc_cat < (FP32_OPC_CAT - 1) ; fp_opc_cat++ ) begin
                                    isNotCovered = fp_cov_arr3[rm][fp_opa_cat][fp_opb_cat][fp_opc_cat] < min_cover;
                                    $display("\t\t\tGroup %0dC = %-6d   %s", fp_opc_cat, fp_cov_arr3[rm][fp_opa_cat][fp_opb_cat][fp_opc_cat], (isNotCovered ? "NOT COVERED" : ""));
                                    zerocov_counter += isNotCovered;
                                    totalcov_counter++;
                                end
                            end 

                        end
                    end

                end

            end

        endfunction

        function void PrintCoverageSummary();
            
            real uncovered_rate;
            real covered_rate;

            uncovered_rate  = (real'(zerocov_counter) / real'(totalcov_counter))*100;
            covered_rate    = 100.0 - uncovered_rate;

            $display("");
            $display("***********************************");
            $display("*   FUNCTIONAL COVERAGE SUMMARY   *");
            $display("***********************************");
            $display("");
            $display("  Covered Coverpoints   = %0d", totalcov_counter - zerocov_counter);
            $display("  Uncovered COVERPOINTS = %0d", zerocov_counter);
            $display("  Total Coverpoints     = %0d", totalcov_counter);
            $display("");
            $display("  Covered Percentage    = %7.4f%%", covered_rate);
            $display("  Uncovered Percentage  = %7.4f%%", uncovered_rate);
            $display("");
            $display("***********************************");
            $display("*   FUNCTIONAL COVERAGE SUMMARY   *");
            $display("***********************************");
            $display("");
        endfunction

    endclass //cov_count

endpackage