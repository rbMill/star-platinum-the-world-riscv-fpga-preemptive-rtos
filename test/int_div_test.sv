`timescale 1ns/100ps

`ifdef VERILATOR
    `include "src/alu_operators/int_div.sv"
    `include "./include/param.sv"
`endif

import param::*;
module int_div_test;
    
    parameter MWIDTH    = 53;
    parameter MAX_ITER  = 7;

    bit                             clk;
    bit                             en;
    bit                             isDouble;
    bit                             ack_i;
    bit         [         2 : 0]    ctrl_i;
    bit         [MWIDTH - 1 : 0]    opa_i;
    bit         [MWIDTH - 1 : 0]    opb_i;
    bit signed  [        12 : 0]    expa_i;
    bit signed  [        12 : 0]    expb_i;
    bit signed  [        12 : 0]    exp_o;
    bit         [MWIDTH - 1 : 0]    quo_o;
    bit         [         2 : 0]    grs_o;
    bit         [        31 : 0]    rem_o;
    bit                             valid_o;
    bit                             withRem;
    bit                             isCorrect;

    int error_count;
    int div_count;
    int rem_count;
    int d_passcount;
    int s_passcount;
    int idiv_passcount;
    int irem_passcount;
    int uidiv_passcount;
    int uirem_passcount;

    int_div div (
        .clk(clk),
        .en(en),
        .ack_i(ack_i),
        .ctrl_i(ctrl_i),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .expa_i(expa_i),
        .expb_i(expb_i),
        .exp_o(exp_o),
        .quo_o(quo_o),
        .rem_o(rem_o),
        .grs_o(grs_o),
        .valid_o(valid_o)
    );

    initial begin
        clk = 0;
        forever #5 clk = !clk;
    end

    `ifdef VCD
        initial begin
            $dumpfile("int_div.vcd");
            $dumpvars(1, div);
        end
    `endif

    initial begin
        en      = 0;
        opa_i   = 0;
        opb_i   = 0;

        @(negedge clk);

        /*********************************************************
                          START OF 53-Bit Division
        *********************************************************/
        `ifdef DOUBLE
            // Special Cases
            repeat (1000) begin
                genInput( 0, {2{$urandom}} , 6 );
                genInput( 0, {64{1'b1}}, 6 );
                genInput( {2{$urandom}}, 1, 6 );
                genInput( 1, {2{$urandom}}, 6 );
            end

            // Random Cases
            repeat (TESTNUM) begin
                genInput( {2{$urandom}}, {2{$urandom}}, 6);
            end
        `endif
        /*********************************************************
                           END OF 53-Bit Division
        *********************************************************/

        /*********************************************************
                          START OF 32-Bit Division
        *********************************************************/
        `ifdef INT
            // Special Cases
            repeat (10000) begin
                genInput( 0, {32{1'b1}}, $urandom % 4);
                genInput( 0, {{1'b1, 31'd0}}, $urandom % 4);
            end
            repeat (TESTNUM) begin
                genInput( 1, $urandom, $urandom % 4);
                genInput( $urandom, 1, $urandom % 4);
                genInput( 1, $urandom, $urandom % 4);
            end

            // Random Cases
            repeat (TESTNUM) begin
                genInput( $urandom, $urandom, $urandom % 4);
            end
        `endif
        /*********************************************************
                           END OF 32-Bit Division
        *********************************************************/

        // /*********************************************************
        //                   START OF 24-Bit Division
        // *********************************************************/
        // // Special Cases
        // repeat (1000) begin
        //     genInput( 0, $urandom % 2**24, 4);
        //     genInput( 0, {24{1'b1}}, 4);
        //     genInput( $urandom % 2**24, 1, 4);
        //     genInput( 1, $urandom % 2**24, 4);
        // end

        // // Random Cases
        // repeat (TESTNUM) begin
        //     genInput( $urandom % 2**24, $urandom % 2**24, 4);
        // end
        // /*********************************************************
        //                    END OF 24-Bit Division
        // *********************************************************/

        $fclose(file);
        $display("       ERROR Count : %d" , error_count);
        $display("         DIV Count : %d" , div_count);
        $display("         REM Count : %d" , rem_count);
        $display(" Double Pass Count : %d" , d_passcount);
        $display(" Single Pass Count : %d" , s_passcount);
        $display(" IntDiv Pass Count : %d" , idiv_passcount);
        $display(" IntRem Pass Count : %d" , irem_passcount);
        $display("UIntDiv Pass Count : %d" , uidiv_passcount);
        $display("UIntRem Pass Count : %d" , uirem_passcount);
        $finish();
    end

    int file = $fopen("./test/tb_results/int_div.txt");
    initial begin

        `ifdef DETAILED_ERROR
            forever begin
                @(posedge clk);
                if (en) begin
                    $fdisplay(file, "TIME       : %t", $time);
                    $fdisplay(file, "State      : %d", div.state);
                    $fdisplay(file, "OpA        : %b %d", div.opa_i, div.opa_i);
                    $fdisplay(file, "OpB        : %b %d", div.opb_i, div.opb_i);
                    $fdisplay(file, "Ctrl       : %d", div.ctrl_i);
                    $fdisplay(file, "CoeffA     : %b", div.coeff_calc.op_a);
                    $fdisplay(file, "CoeffB     : %b", div.coeff_calc.op_b);
                    $fdisplay(file, "CoeffO     : %b", div.coeff_calc.out);
                    $fdisplay(file, "NumReg     : %b", div.num_reg);
                    $fdisplay(file, "NumProd    : %b", div.num_prod);
                    $fdisplay(file, "NumShiftI  : %b", div.num_shift.in);
                    $fdisplay(file, "NumShiftO  : %b", div.num_shift.out);
                    $fdisplay(file, "NumLZCI    : %b", div.num_lzc.in);
                    $fdisplay(file, "NumLZCO    : %b", div.num_lzc.out);
                    $fdisplay(file, "DenReg     : %b", div.den_reg);
                    $fdisplay(file, "DenProd    : %b", div.den_prod);
                    $fdisplay(file, "DenShiftI  : %b", div.den_shift.in);
                    $fdisplay(file, "DenShiftO  : %b", div.den_shift.out);
                    $fdisplay(file, "DenLZCI    : %b", div.den_lzc.in);
                    $fdisplay(file, "DenLZCO    : %b", div.den_lzc.out);
                    $fdisplay(file, "ExpBufCalcA: %d", $signed(div.exp_calc.op_a));
                    $fdisplay(file, "ExpBufCalcB: %d", $signed(div.exp_calc.op_b));
                    $fdisplay(file, "ExpBuf     : %d", $signed(div.exp_buf_reg));
                    $fdisplay(file, "QuoOut     : %b", div.quo_o);
                    $fdisplay(file, "QuoOut     : %0d", div.quo_o);
                    $fdisplay(file, "ExpQuo     : %0d", opa_i / opb_i);
                    $fdisplay(file, "RemOut     : %0d", div.rem_o);
                    $fdisplay(file, "ExpRem     : %0d\n", opa_i % opb_i);
                end
            end
        `endif
    end

    // initial begin
    //     forever begin
    //         @(negedge clk);
    //         if (ctrl_i == 6) $display("Ctrl6");
    //     end
    // end

    // Checker
    initial begin
        $timeformat(-9, 2, " ns", 15);
        forever begin
            @(negedge clk);
            if (valid_o && opb_i != 0) begin
                case (ctrl_i)
                          0: isCorrect = ($signed(opa_i[31:0]) / $signed(opb_i[31:0])) == $signed(quo_o[31:0]);
                          1: isCorrect = ($signed(opa_i[31:0]) % $signed(opb_i[31:0])) == $signed(rem_o[31:0]);
                          2: isCorrect = ($unsigned(opa_i[31:0]) / $unsigned(opb_i[31:0])) == $unsigned(quo_o[31:0]);
                          3: isCorrect = ($unsigned(opa_i[31:0]) % $unsigned(opb_i[31:0])) == $unsigned(rem_o[31:0]);
                    default: isCorrect = 1;
                endcase
                assert ( isCorrect ) begin
                    case (ctrl_i)
                        0: idiv_passcount++;
                        1: irem_passcount++;
                        2: uidiv_passcount++;
                        3: uirem_passcount++;
                        4: s_passcount++;
                        6: $fdisplay(file, "OpA: %b %d\nOpB: %b %d\nQuo: %b %d\nExpA: %d\nExpB: %d\nIExp: %d\nNExp: %d\n", 
                                    opa_i, opa_i, opb_i, opb_i, quo_o, quo_o,$signed(expa_i), 
                                    $signed(expb_i), $signed(div.exp_buf_reg),$signed(div.new_exp_reg));
                    endcase
                end
                else begin
                    $display("TEST FAILED at %t", $time);
                    if (ctrl_i[2:0] == 0) begin
                        $display("Ctrl      : %0d", ctrl_i);
                        $display("opa       : %0d", $signed(opa_i[31:0]));
                        $display("opb       : %0d", $signed(opb_i[31:0]));
                        $display("Quotient  : %0d", $signed(quo_o[31:0]));
                        $display("Exp Quo   : %0d", $signed(opa_i[31:0]) / $signed(opb_i[31:0]));
                        $display("Remainder : %0d", $signed(rem_o));
                        $display("Exp Rem   : %0d", $signed(opa_i[31:0]) % $signed(opb_i[31:0]));
                    end
                    else if (ctrl_i[2:0] == 1) begin
                        $display("Ctrl      : %0d", ctrl_i);
                        $display("opa       : %0d", $unsigned(opa_i[31:0]));
                        $display("opb       : %0d", $unsigned(opb_i[31:0]));
                        $display("Quotient  : %0d", $unsigned(quo_o[31:0]));
                        $display("Exp Quo   : %0d", $unsigned(opa_i[31:0]) / $unsigned(opb_i[31:0]));
                        $display("Remainder : %0d", $unsigned(rem_o));
                        $display("Exp Rem   : %0d", $unsigned(opa_i[31:0]) % $unsigned(opb_i[31:0]));
                    end
                    else begin
                        $display("Ctrl      : %0d", ctrl_i);
                        $display("opa       : %0d", opa_i);
                        $display("opb       : %0d", opb_i);
                        $display("Quotient  : %0d", quo_o);
                        $display("Exp Quo   : %0d", opa_i / opb_i); 
                    end

                        error_count++;
                        `ifdef ERROR
                            $error("\nINCORRECT OUTPUT\n");
                        `endif
                end

                @(negedge int_div_test.clk);
                @(negedge int_div_test.clk);
                @(negedge int_div_test.clk);
                @(negedge int_div_test.clk);

            end
        end
    end

    task automatic genInput(
        input   bit [MWIDTH - 1 : 0] t_opa_i,
        input   bit [MWIDTH - 1 : 0] t_opb_i,
        input   bit [         2 : 0] t_ctrl_i,
        input   bit [        12 : 0] t_expa_i = 0,
        input   bit [        12 : 0] t_expb_i = 0
        );
        
        if (t_ctrl_i[2:1] == 0) begin
            int_div_test.opa_i[31:0] = t_opa_i[31] ? (~t_opa_i[31:0] + 1) : t_opa_i[31:0];
            int_div_test.opb_i[31:0] = t_opb_i[31] ? (~t_opb_i[31:0] + 1) : t_opb_i[31:0];
        end
        else begin
            int_div_test.opa_i = t_opa_i;
            int_div_test.opb_i = t_opb_i;
        end

        int_div_test.ack_i   = 0;
        int_div_test.en      = 1;        
        int_div_test.expa_i  = t_opa_i[52];
        int_div_test.expb_i  = t_opb_i[52];
        int_div_test.ctrl_i  = t_ctrl_i;

        div_count = div_count + (t_ctrl_i == 0 || t_ctrl_i == 2);
        rem_count = rem_count + (t_ctrl_i == 1 || t_ctrl_i == 3);
        repeat (MAX_ITER+5) @(negedge int_div_test.clk);
        int_div_test.ack_i       = 1;
        @(negedge int_div_test.clk);
        int_div_test.en          = 0;
        @(negedge int_div_test.clk);

    endtask //automatic

endmodule