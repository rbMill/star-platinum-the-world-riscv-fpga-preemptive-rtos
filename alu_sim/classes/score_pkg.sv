package score_pkg;
    
    class score;

        int output_count;
        int correct_count;

        longint signed      signed_prod;
        int     unsigned    signed_a;
        longint unsigned    unsigned_prod;

        function bit Check (   input bit [6:0] ctrl        ,
                                input int       int_opa     , input int         int_opb,
                                input longint   dut_out     , input longint     ref_out,
                                input bit [4:0] dut_flags   , input bit [4:0]   ref_flags,
                                output int      int_expected
                             );
            
            bit isCorrect;

            case (ctrl) inside
                [0:21], 44      : begin
                                    int_expected = GetIntExpected(int_opa, int_opb, ctrl);
                                    isCorrect    = int_expected == dut_out[31:0];
                                  end
                [47:48], [68:69]: isCorrect = (dut_out[31:0] == ref_out[31:0]) & (dut_flags == ref_flags);
                        22      : isCorrect = {{32{1'b1}}, int_opa} == dut_out;
                default         : isCorrect = (dut_out == ref_out) & (dut_flags == ref_flags);
            endcase
            
            correct_count += isCorrect;
            output_count++;

            return isCorrect;

        endfunction

        function void PrintScore();

            real passing_perc;
            real error_perc;
            
            passing_perc  = (real'(correct_count) / real'(output_count))*100;
            error_perc    = 100.0 - passing_perc;

            $display("***********************************");
            $display("*         ACCURACY REPORT         *");
            $display("***********************************");
            $display("");
            $display(" Correct Outputs     = %0d", correct_count);
            $display(" Incorrect Outputs   = %0d", output_count - correct_count);
            $display(" Total Outputs       = %0d", output_count);
            $display("");
            $display(" Passing Percentage  = %7.4f%%", passing_perc);
            $display(" Error   Percentage  = %7.4f%%", error_perc);
            $display("");
            $display("***********************************");
            $display("*         ACCURACY REPORT         *");
            $display("***********************************");
            $display("");


        endfunction

        function int GetIntExpected (input int opa, input int opb, input bit [6:0] ctrl);
            case (ctrl)
                0   : return opa + opb;
                1   : return opa - opb;
                2   : return 32'($signed(opa) * $signed(opb));
                3   : begin
                        signed_prod = $signed(opa) * $signed(opb);
                        return signed_prod[63:32];
                    end
                4   : begin
                        signed_a        = opa[31] ? -$signed(opa) : opa;
                        unsigned_prod   = signed_a * opb;
                        signed_prod     = opa[31] ? ~unsigned_prod + 1 : unsigned_prod;
                        return signed_prod[63:32];
                    end
                5   : begin
                        unsigned_prod   = opa * opb;
                        return unsigned_prod[63:32];
                    end
                6   : return $signed(opa)        / $signed(opb);
                7   : return $signed(opa)        % $signed(opb);
                8   : return $unsigned(opa)      / $unsigned(opb);
                9   : return $unsigned(opa)      % $unsigned(opb);
                10  : return $signed(opa)   < $signed(opb);
                11  : return $unsigned(opa) < $unsigned(opb);
                12  : return $signed(opa)   >= $signed(opb);
                13  : return $unsigned(opa) >= $unsigned(opb);
                14  : return $signed(opa)   == $signed(opb);
                15  : return $signed(opa)   != $signed(opb);
                16  : return opa ^   opb;
                17  : return opa |   opb;
                18  : return opa &   opb;
                19  : return opa <<  opb[4:0];
                20  : return opa >>  opb[4:0];
                21  : return opa >>> opb[4:0];
                44  : return opa[31:0];         // Move F to Int
                default: return 0;
            endcase
            
        endfunction

    endclass //score

endpackage