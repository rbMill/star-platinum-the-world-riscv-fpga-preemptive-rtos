`ifdef VERILATOR
    `timescale 1ns/100ps
`else
    `timescale 1 ps/ 1 ps
`endif

import typedefs::*;
import randclass_pkg::*;

module alu_power;
    
    int             counter;

    logic           clk;
    logic           rst_n;
    logic           valid_i;
    logic           fpdisable_i;
    logic           ack_i;
    logic [ 1:0]    whichOperand_i;
    logic [63:0]    op_i;
    logic [ 1:0]    opgroup_i;
    logic [ 4:0]    ctrl_i;
    logic [ 2:0]    rm_i;
    logic [ 2:0]    drm_i;
    logic [63:0]    out_o;
    logic [ 4:0]    flags_o;
    logic           valid_o;

    logic [ 4:0]    rndm_ctrl;
    logic [ 2:0]    rndm_rm;
    logic [ 2:0]    rndm_drm;
    logic [63:0]    rndm_opa;
    logic [63:0]    rndm_opb;
    logic [63:0]    rndm_opc;

    // Class
    randclass rndm = new();

    alu_top_wrapper dut (
        .clk           (clk),         
        .rst_n         (rst_n),         
        .valid_i       (valid_i),             
        .fpdisable_i   (fpdisable_i),                 
        .ack_i         (ack_i),         
        .whichOperand_i(whichOperand_i),                 
        .op_i          (op_i),         
        .opgroup_i     (opgroup_i),             
        .ctrl_i        (ctrl_i),         
        .rm_i          (rm_i),         
        .drm_i         (drm_i),         
        .out_o         (out_o),         
        .flags_o       (flags_o),             
        .valid_o       (valid_o)             
    );

    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        $dumpfile("separate_alu.vcd");
        $dumpvars(0, dut);
    end

    input_decoder decode (
        .clk            (clk),
        .rst_n          (rst_n),
        .ctrl_i         (rndm_ctrl),
        .rm_i           (rndm_rm),
        .drm_i          (rndm_drm),
        .opa_i          (rndm_opa),
        .opb_i          (rndm_opb),
        .opc_i          (rndm_opc),
        .dut_opa_o      (opa_i),
        .dut_opb_o      (opb_i),
        .dut_opc_o      (opc_i),
        .dut_ctrl_o     (ctrl_i),
        .dut_rm_o       (rm_i),
        .dut_drm_o      (drm_i),
        .dut_opgroup_o  (opgroup_i)
    );

    initial begin
        counter = 0;
        valid_i = 0;
        rndm_ctrl       = 0;
        rndm_rm         = 0;
        rndm_drm        = 0;
        rndm_opa        = 0;
        rndm_opb        = 0;
        rndm_opc        = 0;
        fpdisable_i     = 0;
        whichOperand_i  = 0;
        op_i            = 0;

        rst_n = 0;
        repeat (20) @(posedge clk);
        rst_n = 1;
        @(posedge clk);

        repeat (15035) begin
            ack_i = 0;
            void'(rndm.manual_randomize());

            rndm_ctrl = rndm.ctrl;
            rndm_rm   = rndm.rm;
            rndm_drm  = rndm.drm;
            rndm_opa  = rndm.opa;
            rndm_opb  = rndm.opb;
            rndm_opc  = rndm.opc;
            counter++;

            @(negedge clk);
            valid_i         = 1;
            whichOperand_i  = 0;
            op_i            = rndm_opa;
            @(negedge clk);
            whichOperand_i  = 1;
            op_i            = rndm_opb;
            @(negedge clk);
            whichOperand_i  = 2;
            op_i            = rndm_opc;
            @(negedge clk);

            whichOperand_i  = 3;
            wait(valid_o);
            
            @(negedge clk);

            valid_i         = 0;
            ack_i           = 1;
            whichOperand_i  = 0;

            @(negedge clk);
        end

        $finish();

    end

endmodule