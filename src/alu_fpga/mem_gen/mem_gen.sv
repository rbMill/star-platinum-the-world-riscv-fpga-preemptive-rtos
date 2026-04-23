`timescale 1ns/100ps

import typedefs::*;
import randclass_pkg::*;
import expclass_pkg::*;
import write2file_pkg::*;

module mem_gen;
    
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

    // CLASS SIGNALS
    bit [6:0]               class_ctrl;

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
    randclass   rndm        = new();
    expclass    exp_class   = new();
    write2file  write_class;

    // TEST-RELATED VALUES
    int testnum;
    int testnum_count;
    int testexp;
    event write;

    // FILES TO WRITE
    int alu_txt;
    int alu_mif;

    // EXPECTED OUTPUTS TO WRITE
    longint     expected_out;
    bit [4:0]   expected_flags;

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
        $dumpfile("mem_gen.fst");
        $dumpvars(0, dut);
    end

    initial begin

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
            testnum = 1024;
        end

        @(posedge ref_clk);

        alu_txt         = $fopen("src/alu_fpga/mem_files/alu_mem.txt", "w");    
        alu_mif         = $fopen("src/alu_fpga/mem_files/alu_mem.mif", "w");

        write_class     = new(alu_txt, alu_mif, testnum);

        testnum_count   = 0;

        @(posedge ref_clk);

        Reset(0);
        Reset(1);

        repeat (testnum) begin : TEST_LOOP
            dut_ack_i = 0;
            void'(rndm.randomize());
            class_ctrl = rndm.ctrl;
            @(negedge dut_clk);

            valid_i = 1;

            case (rndm.ctrl) inside 
                [0:22], 44: wait(dut_valid_o);
                default:    wait(dut_valid_o & ref_valid_o);
            endcase
            
            @(negedge dut_clk);

            exp_class.GetExpResult(
                rndm.ctrl,
                dut_opa[31:0],
                dut_opb[31:0],
                ref_out,
                ref_flags,
                expected_out,
                expected_flags
            );

            // PUT HERE THE WRITING TO FILE
            write_class.WriteAll(
                testnum_count,
                dut_opa,
                dut_opb,
                dut_opc,
                expected_out,
                expected_flags,
                dut_ctrl, dut_opgroup, dut_rm, dut_drm,
                ( testnum  == testnum_count + 1 )
            );
            -> write;

            @(negedge dut_clk);

            valid_i = 0;
            dut_ack_i = 1;
            Reset(1);

            @(negedge dut_clk);

            testnum_count++;
                    
        end

        $fclose(alu_txt);
        $fclose(alu_mif);

        $finish();

    end

    task automatic Reset(input bit isRefRst);
        
        if (isRefRst) begin
            @(negedge ref_clk);
            mem_gen.ref_rst = 0;
            @(negedge ref_clk);
            mem_gen.ref_rst = 1;
        end
        else begin
            @(negedge dut_clk);
            mem_gen.dut_rst = 0;
            @(negedge dut_clk);
            mem_gen.dut_rst = 1;
        end

    endtask //automatic 

endmodule