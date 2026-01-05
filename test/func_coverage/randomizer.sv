
package randomizer_pkg;
    
    class randomizer;
        
        // Generates Random Double Inputs
        rand bit [51:0] d_mantA;
        rand bit [51:0] d_mantB;
        rand bit [10:0] d_expA;
        rand bit [10:0] d_expB;
            real        doubleA;
            real        doubleB;

        // Generates Random Single Inputs
        rand bit [23:0] s_mantA;
        rand bit [23:0] s_mantB;
        rand bit [ 7:0] s_expA;
        rand bit [ 7:0] s_expB;
            real        singleA;
            real        singleB;

        // Generates Random Sign
        rand bit        signA;
        rand bit        signB;

        // Generates Random Signed Integer Inputs
        rand int        intA;
        rand int        intB;
        
        // Generates Random ctrl and rm
        rand bit [ 2:0] ctrl;
        rand bit [ 2:0] rm;

        // Outputs
             bit [31:0] int_o;
             real       single_o;
             real       double_o;

        // Placeholder for Binary Representation of FP Results
             bit [63:0] single_bin;
             bit [63:0] double_bin;

    endclass //uni_addsub_cov

endpackage