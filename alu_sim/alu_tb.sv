`timescale 1ns/100ps

import typedefs::*;
import normcov_pkg::*;
import rand_pkg::*;
import score_pkg::*;

module alu_tb;
    
    // CLOCK AND RESET SIGNALS
    bit                     dut_clk;
    bit                     ref_clk;
    bit                     dut_rst;
    bit                     ref_rst;

    // VALID SIGNAL
    bit                     valid_i;

    // DUT SIGNALS
    bit                     dut_ack_i;
    bit                     dut_fpdisable_i;
    longint                 dut_opa;
    longint                 dut_opb;
    longint                 dut_opc;
    bit [4:0]               dut_ctrl;
    bit [1:0]               dut_opgroup;
    bit [2:0]               dut_rm;
    bit [2:0]               dut_drm;
    longint                 dut_out;
    bit [4:0]               dut_flags;
    bit                     dut_valid_o;
    
    // CVFPU SIGNALS
    bit [2:0][63:0]         ref_operands;
    fpnew_pkg::roundmode_e  ref_rnd_mode;
    fpnew_pkg::operation_e  ref_op;
    bit                     ref_op_mod;
    fpnew_pkg::fp_format_e  ref_srcfmt;
    fpnew_pkg::fp_format_e  ref_dstfmt;
    fpnew_pkg::int_format_e ref_intfmt;
    longint                 ref_out;
    bit                     ref_valid_o;
    bit [4:0]               ref_flags;

    // INT EXPECTED SIGNAL
    int int_expected;

    // CLASSES
    normcov     cov;
    randomizer  rndm;
    score       scr;

    // TEST-RELATED VALUES
    int test_code;
    int testnum;
    int testexp;
    int min_cover;
    int timeout;
    time base_timeout = 100ms;
    string wave_file;

    // EVENTS
    event sampling;
    event incorrect;

    `ifdef SEP_ALU
        sep_alu_top dut (
            .clk        (dut_clk),
            .rst_n      (dut_rst),
            .fpdisable_i(dut_fpdisable_i),
            .valid_i    (valid_i),
            .ack_i      (dut_ack_i),
            .opa_i      (dut_opa),
            .opb_i      (dut_opb),
            .opc_i      (dut_opc),
            .opgroup_i  (dut_opgroup),
            .ctrl_i     (dut_ctrl),
            .rm_i       (dut_rm),
            .drm_i      (dut_drm),
            .out_o      (dut_out),
            .flags_o    (dut_flags),
            .valid_o    (dut_valid_o)
        );
    `else
        alu_top dut (
            .clk        (dut_clk),
            .rst_n      (dut_rst),
            .fpdisable_i(dut_fpdisable_i),
            .valid_i    (valid_i),
            .ack_i      (dut_ack_i),
            .opa_i      (dut_opa),
            .opb_i      (dut_opb),
            .opc_i      (dut_opc),
            .opgroup_i  (dut_opgroup),
            .ctrl_i     (dut_ctrl),
            .rm_i       (dut_rm),
            .drm_i      (dut_drm),
            .out_o      (dut_out),
            .flags_o    (dut_flags),
            .valid_o    (dut_valid_o)
        );
    `endif
    /*verilator tracing_off*/
    fpnew_top #(
        .Features       ( fpnew_pkg::RV64D          ),
        .Implementation ( fpnew_pkg::DEFAULT_NOREGS ),
        .TagType        ( logic                     )
    ) ref_model (
        .clk_i          (ref_clk),
        .rst_ni         (ref_rst),
        .operands_i     (ref_operands),
        .rnd_mode_i     (ref_rnd_mode),
        .op_i           (ref_op),
        .op_mod_i       (ref_op_mod),
        .src_fmt_i      (ref_srcfmt),
        .dst_fmt_i      (ref_dstfmt),
        .int_fmt_i      (ref_intfmt),
        .in_valid_i     (valid_i),
        .result_o       (ref_out),
        .status_o       (ref_flags),
        .out_valid_o    (ref_valid_o)
    );
    /*verilator tracing_on*/

    input_decoder decode (
        .clk            (dut_clk),
        .rst_n          (dut_rst),
        .ctrl_i         (rndm.ctrl),
        .rm_i           (rndm.rm),
        .drm_i          (rndm.drm),
        .opa_i          (rndm.opa),
        .opb_i          (rndm.opb),
        .opc_i          (rndm.opc),
        .ref_operands_o (ref_operands),
        .ref_rnd_mode_o (ref_rnd_mode),
        .ref_op_o       (ref_op),
        .ref_opmod_o    (ref_op_mod),
        .ref_srcfmt_o   (ref_srcfmt),
        .ref_dstfmt_o   (ref_dstfmt),
        .ref_intfmt_o   (ref_intfmt),
        .dut_opa_o      (dut_opa),
        .dut_opb_o      (dut_opb),
        .dut_opc_o      (dut_opc),
        .dut_ctrl_o     (dut_ctrl),
        .dut_rm_o       (dut_rm),
        .dut_drm_o      (dut_drm),
        .dut_opgroup_o  (dut_opgroup)
    );

    initial begin
        dut_clk = 0;
        forever #2 dut_clk = ~dut_clk;
    end

    initial begin
        ref_clk = 0;
        forever #1 ref_clk = ~ref_clk;
    end

    initial begin

        @(posedge ref_clk);

        if ($test$plusargs("wave")) begin
            if ($value$plusargs("wname=%s", wave_file)) begin
            end
            else begin
                wave_file = $sformatf("waves/alu_%d.fst", test_code);
            end

            $dumpfile(wave_file);
            $dumpvars(0, dut);
        end

    end

    initial begin

        // SETS THE TIMEOUT
        if ($value$plusargs("timeout=%d", timeout)) begin
        end
        else begin
            timeout = 10;
        end

        if (timeout != 0) begin
            #(timeout*base_timeout);
            
            scr.PrintScore();
            cov.PrintCoverage(min_cover);

            #10;

            $error("\n\nTIMEOUT\n");
        end 

    end

    initial begin

        rndm    = new();
        scr     = new();

        // DETERMINES WHICH TEST TO PERFORM
        if ($value$plusargs("tcode=%d", test_code)) begin
            if (test_code < 70) begin
                rndm.ctrl = test_code;
            end
            else begin
                $error("\n\nINVALID TEST NUMBER \n");
            end
        end
        else begin
            $error("\n\nMISSING TEST NUMBER \n");
        end

        // SETS THE MINIMUM COVERCOUNT
        if ($value$plusargs("mincov=%d", min_cover)) begin
            if (min_cover > 0) begin
                min_cover = min_cover;
            end
            else begin
                $error("\n\nMINIMUM COVERCOUNT MUST BE GREATER THAN 0\n");
            end
        end
        else begin
            min_cover = 10;
        end

        @(posedge ref_clk);

        // DETERMINES THE NUMBER OF TEST VECTORS
        if ($value$plusargs("tnum=%d", testexp)) begin
            if (testexp < 31) begin
                testnum = 2**testexp;
            end
            else begin
                $error("\n INVALID TEST EXPONENT \n");
            end
        end
        else begin
            testnum = GetTestNum(rndm.ctrl);
        end

        @(posedge ref_clk);

        cov = new(GetNumInputs(rndm.ctrl), GetInputDataType(rndm.ctrl));

        @(posedge ref_clk);
        
        // Sets the Number of Test Vectors in the whole simulation
        randomizer::testnum = testnum;

        @(posedge ref_clk);
        
        Reset(0);
        Reset(1);

        repeat (testnum) begin : TEST_LOOP
            dut_ack_i = 0;
            rndm.manual_rand(rndm.ctrl);
            @(negedge dut_clk);

            valid_i = 1;

            case (rndm.ctrl) inside 
                [0:22], 44: wait(dut_valid_o);
                default:    wait(dut_valid_o & ref_valid_o);
            endcase
            
            @(negedge dut_clk);

            if ( cov.Sample(dut_opa, dut_opb, dut_opc, rndm.rm, rndm.drm)) -> sampling;
            if (!scr.Check(rndm.ctrl, dut_opa, dut_opb, dut_out, ref_out, dut_flags, ref_flags, int_expected)) -> incorrect;
            cov.CheckNotNaNBox(rndm.ctrl, dut_opa, dut_opb, dut_opc);

            @(negedge dut_clk);

            valid_i = 0;
            dut_ack_i = 1;
            Reset(1);

            @(negedge dut_clk);
            
        end

        scr.PrintScore();
        cov.PrintCoverage(min_cover);

        $finish();

    end

    function int GetTestNum(input int ctrl);
        
        case (ctrl) inside
            [ 0:21], [31:43], [53:65]   : return 2**21; 
            [22:26], [44:48], [66:69]   : return 2**19; 
            [27:30], [49:52]            : return 2**24; 
            default                     : return 1000;
        endcase
        
    endfunction

    function bit [2:0] GetInputDataType(input int ctrl);
        
        case (ctrl) inside
            [0 :26]: return 3'b001;
            [27:48]: return 3'b010;
            [49:69]: return 3'b100;
            default: return 3'b000;
        endcase
        
    endfunction

    task automatic Reset(input bit isRefRst);
        
        if (isRefRst) begin
            @(negedge ref_clk);
            alu_tb.ref_rst = 0;
            @(negedge ref_clk);
            alu_tb.ref_rst = 1;
        end
        else begin
            @(negedge dut_clk);
            alu_tb.dut_rst = 0;
            @(negedge dut_clk);
            alu_tb.dut_rst = 1;
        end

    endtask //automatic 

    function bit [1:0] GetNumInputs(input int ctrl);
        case (ctrl) inside
            [19:26], [44:48], [66:69]: begin        // Use randomizer.opc for 1 input instructions
                return 1;
            end
            [ 0:18], [31:43], [53:65] : begin       // Use randomizer.opb and randomizer.opc for 2-input instructions
                return 2;
            end
            default: begin
                return 3;
            end
        endcase
    endfunction

endmodule