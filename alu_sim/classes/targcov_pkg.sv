import params::*;

package targcov_pkg;
    
    class targcov;

        localparam FPCAT_I = 4;

        static int int_targcov_arr  [INT_OPA_CAT][INT_OPB_CAT];
        static int nanbox_targcov_arr [FPCAT_I][FPCAT_I][FPCAT_I];

    endclass //cov_count

endpackage