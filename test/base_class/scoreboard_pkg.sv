package scoreboard_pkg;
    import typedefs::dataformat_t;

    class scoreboard;
        int int_test_count;
        int int_error_count;
        int fps_test_count;
        int fps_error_count;
        int fpd_test_count;
        int fpd_error_count;

        real int_test_percent;
        real fps_test_percent;
        real fpd_test_percent;

        function void print_error(  
            dataformat_t datatype,
            bit [ 2:0] ctrl,
            bit [ 2:0] rm,
            bit [63:0] op_a,
            bit [63:0] op_b,
            bit [63:0] dut_out,
            bit [63:0] exp_out,
            bit [ 2:0] dut_flags = 0,
            bit [ 2:0] exp_flags = 0
        );
            $display("CTRL: %d RM: %d", ctrl, rm);
            $display("OpA: %s OpB: %s", ToReadableBinary(op_a, datatype), ToReadableBinary(op_b, datatype));
            $display("DUT Out: %s Flags: %b", ToReadableBinary(dut_out, datatype), dut_flags);
            $display("EXP Out: %s Flags: %b", ToReadableBinary(exp_out, datatype), exp_flags);
            
        endfunction

        function void print_summary();
            
            int_test_percent = (real'(int_test_count - int_error_count) / int_test_count) * 100;
            fps_test_percent = (real'(fps_test_count - fps_error_count) / fps_test_count) * 100;
            fpd_test_percent = (real'(fpd_test_count - fpd_error_count) / fpd_test_count) * 100;

            $display("*************************************");
            $display("****                             ****");
            $display("****     SIMULATION  RESULTS     ****");
            $display("****       Accuracy Report       ****");
            $display("****                             ****");
            $display("*************************************");
            $display("****                             ****");
            $display("****   INTEGER     = %-5.2f%%     ****", int_test_percent);
            $display("****   # of Inputs = %-10d  ****", int_test_count);
            $display("****                             ****");
            $display("****   SINGLE      = %-5.2f%%     ****", fps_test_percent);
            $display("****   # of Inputs = %-10d  ****", fps_test_count);
            $display("****                             ****");
            $display("****   DOUBLE      = %-5.2f%%     ****", fpd_test_percent);
            $display("****   # of Inputs = %-10d  ****", fpd_test_count);
            $display("****                             ****");
            $display("*************************************");
            
        endfunction

        function string ToReadableBinary(bit [63:0] in, dataformat_t datatype = NO_UNDERSCORE);
            case (datatype)
                NO_UNDERSCORE: begin
                    return $sformatf("%b", in);   
                end 
                INT_WITH_UNDERSCORE: begin
                    return $sformatf("%b_%b", in[63:32], in[31:0]);   
                end
                SINGLE_WITH_UNDERSCORE: begin
                    return $sformatf("%b_%b_%b_%b_%b", in[63], in[62:60], in[59 -: 8], in[51 -: 23], in[28:0]);        
                end
                DOUBLE_WITH_UNDERSCORE: begin
                    return $sformatf("%b_%b_%b", in[63], in[62 -: 11], in[51:0]);
                end
            endcase
        endfunction

        function real ToReal (input bit isDouble = 1, input bit [63:0] in);
            bit [63:0] formatted_fp;
            if (isDouble) begin
                formatted_fp = in;
                return $bitstoreal(formatted_fp);
            end
            else begin
                formatted_fp = {in[63], 11'(in[59:52] - 127 + 1023), in[51 -: 23], 29'd0};
                return $bitstoreal(formatted_fp);
            end
        endfunction

    endclass //scoreboard
    
endpackage