`ifdef VERILATOR
    `include "include/param.sv"
`endif

import param::*;
package randomizer_pkg;
    
    class rand_class;
        
        // Generates Random Double Inputs
        rand bit [51:0] d_mantA;
        rand bit [51:0] d_mantB;
        rand bit [10:0] d_expA;
        rand bit [10:0] d_expB;

        // Generates Random Single Inputs
        rand bit [23:0] s_mantA;
        rand bit [23:0] s_mantB;
        rand bit [ 7:0] s_expA;
        rand bit [ 7:0] s_expB;

        // Generates Random Sign
        rand bit        signA;
        rand bit        signB;

        // Generates Random Signed Integer Inputs
        rand int        intA;
        rand int        intB;
        
        // Generates Random ctrl and rm
        rand bit [ 2:0] ctrl;
        rand bit [ 2:0] rm;

             bit [63:0] op_a;
             bit [63:0] op_b;

    endclass //uni_addsub_cov

endpackage
