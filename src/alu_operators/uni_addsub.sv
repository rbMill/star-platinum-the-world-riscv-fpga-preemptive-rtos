`include "src/alu_operators/addsub.sv"

/*

    INPUT: Double
        op_a = doubleA
        op_b = doubleB
        out  = doubleOut

    Input: Single
        op_a = {32'd0, singleA}
        op_b = {32'd0, singleB}

    Input: Int
        op_a = {32'd0, intA}
        op_b = {32'd0, intB}

    CTRL:
        0 - Integer Addition
        1 - Integer Subtraction
        2 - FP Single Addition
        3 - FP Single Subtraction
        4 - FP Double Addition
        5 - FP Double Subtraction
        
*/

module uni_addsub
(
    input   logic [63:0] op_a,
    input   logic [63:0] op_b,
    input   logic [ 2:0] ctrl,
    output  logic [63:0] out
);
    
    ////////////////////////////////////////////////////////////////////
    
    // Instantiate the Align & Compare for the Floating Point Add/Sub //

    ////////////////////////////////////////////////////////////////////


    addsub #(53) add_sub (  .op_a(),
                            .op_b(),
                            .mode(),
                            .out());


    logic [52:0] addsub_opa;
    logic [52:0] addsub_opb;

    /*
        PMPS
        - Align
    */

    always_comb begin : blockName
        
    end

endmodule