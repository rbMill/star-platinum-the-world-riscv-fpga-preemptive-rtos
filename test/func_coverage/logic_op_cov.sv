`include "include/typedefs.sv"
`include "include/param.sv"

import typedefs::*;
import param::*;
package logic_op_pkg;
    
    class logic_op_cov;
        rand bit [31:0] op_a;
        rand bit [31:0] op_b;
        rand logop_ctrl_t ctrl;

        typedef int assarray_t[string];
        assarray_t cov_array[logop_ctrl_t];

        function new();
            for (int i = 0 ; i<8 ; i++ ) begin
                cov_array[logop_ctrl_t'(i)] = '{
                    "z_z"   : 0,
                    "o_o"   : 0,
                    "z_o"   : 0,
                    "def1"  : 0,
                    "def2"  : 0,
                    "def3"  : 0,
                    "def4"  : 0,
                    "def5"  : 0
                };
            end
        endfunction 

        function void GetExpected(output bit [31:0] x_out);
            case (ctrl)
                XOR  : begin
                    x_out = op_a ^ op_b;
                end 

                OR   : begin
                    x_out = op_a | op_b;
                end

                AND  : begin
                    x_out = op_a & op_b;
                end  

                SLL  : begin
                    x_out = op_a << op_b[4:0];
                end

                SRL  : begin
                    x_out = op_a >> op_b[4:0];
                end

                SRA  : begin
                    x_out = $signed(op_a) >>> op_b[4:0];
                end

                default : begin
                    x_out = 32'd0;
                end 
            endcase
            
        endfunction

        function void sample();
        /*
            FUNCTIONAL COVERAGE

                1. CORNER CASES
                    1.1. Min and Min
                    1.2. Max and Max
                    1.3. Min and Max

                2. DEFAULT VALUES (split into 5 groups with equal intervals)
        */

            bit z_z_cond    = (op_a == 0) && (op_b == 0);
            bit o_o_cond    = (op_a == 32'hFFFFFFFF) && (op_b == 32'hFFFFFFFF);
            bit z_o_cond    = ((op_a == 0) && (op_b == 32'hFFFFFFFF)) || ((op_a == 32'hFFFFFFFF) && (op_b == 0));
            bit def1_cond   = ( (op_a > 0) && (op_a <= 32'h33333333) ) && ( (op_b > 0) && (op_b <= 32'h33333333) );
            bit def2_cond   = ( (op_a > 32'h33333333) && (op_a <= 32'h66666666) ) && ( (op_b > 32'h33333333) && (op_b <= 32'h66666666) );  
            bit def3_cond   = ( (op_a > 32'h66666666) && (op_a <= 32'h99999999) ) && ( (op_b > 32'h66666666) && (op_b <= 32'h99999999) );
            bit def4_cond   = ( (op_a > 32'h99999999) && (op_a <= 32'hCCCCCCCC) ) && ( (op_b > 32'h99999999) && (op_b <= 32'hCCCCCCCC) );
            bit def5_cond   = ( (op_a > 32'hCCCCCCCC) && (op_a < 32'hFFFFFFF) ) && ( (op_b > 32'hCCCCCCCC) && (op_b < 32'hFFFFFFFF) );

            cov_array[ctrl]["z_z"]    += z_z_cond ? cov_array[ctrl]["z_z"] + 1 : cov_array[ctrl]["z_z"];
            cov_array[ctrl]["o_o"]    += o_o_cond ? cov_array[ctrl]["o_o"] + 1 : cov_array[ctrl]["o_o"];
            cov_array[ctrl]["z_o"]    += z_o_cond ? cov_array[ctrl]["z_o"] + 1 : cov_array[ctrl]["z_o"];
            cov_array[ctrl]["def1"]  += def1_cond ? cov_array[ctrl]["def1"] + 1 : cov_array[ctrl]["def1"];
            cov_array[ctrl]["def2"]  += def2_cond ? cov_array[ctrl]["def2"] + 1 : cov_array[ctrl]["def2"];
            cov_array[ctrl]["def3"]  += def3_cond ? cov_array[ctrl]["def3"] + 1 : cov_array[ctrl]["def3"];
            cov_array[ctrl]["def4"]  += def4_cond ? cov_array[ctrl]["def4"] + 1 : cov_array[ctrl]["def4"];
            cov_array[ctrl]["def5"]  += def5_cond ? cov_array[ctrl]["def5"] + 1 : cov_array[ctrl]["def5"];
            
        endfunction

        function void print_cover();

            int file = $fopen("coverage_report/logic_op_cov.txt");
            assarray_t array_buf;

            foreach (cov_array[CTRL]) begin
                $fdisplay(file);
                array_buf = cov_array[CTRL];
                foreach(array_buf[COVPOINT_KEY]) begin
                    $fdisplay(file, "CTRL: %d Coverpoint: %-8s -> Count: %d", CTRL, COVPOINT_KEY, array_buf[COVPOINT_KEY]);
                end
            end

            $fclose(file);

        endfunction

        function bit isCovered(int min_cover);

            int zerocov_count = 0;
            assarray_t array_buf;
            foreach(cov_array[CTRL]) begin
                array_buf = cov_array[CTRL];
                foreach(array_buf[COVPOINT_KEY]) begin
                    if (array_buf[COVPOINT_KEY] < min_cover) zerocov_count++;
                end
            end

            return zerocov_count != 0;
            
        endfunction

    endclass 


endpackage

