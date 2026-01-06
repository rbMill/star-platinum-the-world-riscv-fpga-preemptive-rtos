`ifdef VERILATOR
    `include "include/param.sv"
    `include "src/alu_operators/aligner.sv"
    `include "test/func_coverage/aligner_cov.sv"
`endif 

import aligner_pkg::*;
import param::*;
module aligner_test;
    
    bit [EFF_WIDTH:0] manta_o;                     
    bit [EFF_WIDTH:0] mantb_o;                     
    bit [       10:0] exp_o; 
    bit [EFF_WIDTH:0] x_manta_o;                     
    bit [EFF_WIDTH:0] x_mantb_o;                     
    bit [       10:0] x_exp_o; 

    aligner dut (   .isDouble(comp.isDouble),
                    .manta_i(comp.mant_a),
                    .mantb_i(comp.mant_b),
                    .expa_i(comp.exp_a),
                    .expb_i(comp.exp_b),
                    .manta_o(manta_o),
                    .mantb_o(mantb_o),
                    .exp_o(exp_o));

    `ifdef TIMEOUT
        initial begin
            #1000ms;
            $display("TIMEOUT");
            comp.print_cover();
            $finish();
        end
    `endif

    aligner_cov comp = new();

    initial begin
        do begin
            
            repeat(TESTNUM) begin
                void'(comp.randomize());
                #1; comp.GetExpected(x_manta_o, x_mantb_o, x_exp_o);
                #1; comp.sample();

                assert ((manta_o == x_manta_o) && (mantb_o == x_mantb_o) && (exp_o == x_exp_o)) begin
                    `ifdef PASS
                        $display("PASSED\nInput:");
                        $display("IsDouble: %b, ExpA: %5d MantA: %b_%b_%b", comp.isDouble, comp.exp_a, comp.mant_a[MWIDTH -: 24], comp.mant_a[MWIDTH-24 -: 29], 3'b0);
                        $display("IsDouble: %b, ExpB: %5d MantB: %b_%b_%b", comp.isDouble, comp.exp_b, comp.mant_b[MWIDTH -: 24], comp.mant_b[MWIDTH-24 -: 29], 3'b0);
                        $display("\nOutput");
                        $display("Actual       ExpA: %5d MantA: %b_%b_%b", dut.exp_o, dut.manta_o[EFF_WIDTH -: 24],  dut.manta_o[EFF_WIDTH-24 -: 29],  dut.manta_o[2:0]);
                        $display("Expected     ExpA: %5d MantA: %b_%b_%b", x_exp_o, x_manta_o[EFF_WIDTH -: 24],  x_manta_o[EFF_WIDTH-24 -: 29],  x_manta_o[2:0]);
                        $display();
                        $display("Actual       ExpB: %5d MantB: %b_%b_%b", dut.exp_o, dut.mantb_o[EFF_WIDTH -: 24],  dut.mantb_o[EFF_WIDTH-24 -: 29],  dut.mantb_o[2:0]);
                        $display("Expected     ExpB: %5d MantB: %b_%b_%b", x_exp_o, x_mantb_o[EFF_WIDTH -: 24],  x_mantb_o[EFF_WIDTH-24 -: 29],  x_mantb_o[2:0]);
                    `endif
                end 
                else begin
                    $display("TEST FAILED");
                    $display("Input:");
                    $display("IsDouble: %b, ExpA: %5d MantA: %b_%b_%b", comp.isDouble, comp.exp_a, comp.mant_a[MWIDTH -: 24], comp.mant_a[MWIDTH-24 -: 29], 3'b0);
                    $display("IsDouble: %b, ExpB: %5d MantB: %b_%b_%b", comp.isDouble, comp.exp_b, comp.mant_b[MWIDTH -: 24], comp.mant_b[MWIDTH-24 -: 29], 3'b0);
                    $display("\nOutput");
                    $display("Actual       ExpA: %5d MantA: %b", dut.exp_o, dut.manta_o);
                    $display("Expected     ExpA: %5d MantA: %b", x_exp_o, x_manta_o);
                    $display("Actual       ExpA: %5d MantA: %b_%b_%b", dut.exp_o, dut.manta_o[EFF_WIDTH -: 24],  dut.manta_o[EFF_WIDTH-24 -: 29],  dut.manta_o[2:0]);
                    $display("Expected     ExpA: %5d MantA: %b_%b_%b", x_exp_o, x_manta_o[EFF_WIDTH -: 24],  x_manta_o[EFF_WIDTH-24 -: 29],  x_manta_o[2:0]);
                    $display();
                    $display("Actual       ExpB: %5d MantB: %b", dut.exp_o, dut.mantb_o);
                    $display("Expected     ExpB: %5d MantB: %b", x_exp_o, x_mantb_o);
                    $display("Actual       ExpB: %5d MantB: %b_%b_%b", dut.exp_o, dut.mantb_o[EFF_WIDTH -: 24],  dut.mantb_o[EFF_WIDTH-24 -: 29],  dut.mantb_o[2:0]);
                    $display("Expected     ExpB: %5d MantB: %b_%b_%b", x_exp_o, x_mantb_o[EFF_WIDTH -: 24],  x_mantb_o[EFF_WIDTH-24 -: 29],  x_mantb_o[2:0]);
                    $error();
                end
            end

            `ifdef PARTIAL_COV
                $display("PARTIAL COVERAGE RESULT DONE");
                comp.print_cover();
            `endif
        end
        while (comp.isCovered(MIN_COVER));

        $display("TEST PASSED");
        comp.print_cover();
        $display("See coverage_report/aligner_cov.txt for the functional coverage result");
        $finish();
    end

endmodule
