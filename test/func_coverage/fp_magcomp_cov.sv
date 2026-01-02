`include "include/param.sv"
`include "include/typedefs.sv"
/*

    FUNCTIONAL COVERAGE
    1.  Normal
    1a. Positive - Positive
    1b. Positive - Negative
    1c. Negative - Positive
    1d. Negative - Negative

    2.  Normal x Zero
    2a. Positive - Positive Zero
    2b. Positive - Negative Zero
    2c. Negative - Positive Zero
    2d. Negative - Negative Zero

    3. Corner Cases
    3a. Most Positive - Most Positive
    3b. Most Positive - Most Negative
    3c. Most Negative - Most Positive
    3d. Most Negative - Most Negative

    4. Corner Cases x Normal
    4a. Most Positive - Positive
    4b. Most Positive - Negative
    4c. Most Negative - Positive
    4d. Most Negative - Negative

    5. Corner Cases x Zero
    5a. Most Positive - Positive Zero
    5b. Most Positive - Negative Zero
    5c. Most Negative - Positive Zero
    5d. Most Negative - Negative Zero

    6. Zeroes
    6a. Positive Zero - Positive Zero
    6b. Positive Zero - Negative Zero
    6c. Negative Zero - Positive Zero
    6d. Negative Zero - Negative Zero

*/

import param::EPSILON;
import typedefs::*;
package fp_magcomp_pkg;

    class fp_magcomp_cov;
        rand    bit [51:0] mant_a;
        rand    bit [51:0] mant_b;
                bit [10:0] exp_a;
                bit [10:0] exp_b;
        randc   bit        sign_a;
        randc   bit        sign_b;
        rand    bit        isDouble;
                bit [63:0] op_a;
                bit [63:0] op_b;
                int        rand_count;

                real       doubleA;
                real       doubleB;
                real       singleA;
                real       singleB;
                bit [63:0] b_doubleA;
                bit [63:0] b_doubleB;
                bit [63:0] b_singleA;
                bit [63:0] b_singleB;

                bit [22:0] s_mant_a;
                bit [22:0] s_mant_b;
                bit [ 7:0] s_exp_a;
                bit [ 7:0] s_exp_b;

        // Functional Coverage Conditions
        bit normposA;
        bit normnegA;
        bit mostposA;
        bit mostnegA;
        bit zeroposA;
        bit zeronegA;
        bit normposB;
        bit normnegB;
        bit mostposB;
        bit mostnegB;
        bit zeroposB;
        bit zeronegB;

        // typedef int ass_array_t[string];
        // typedef ass_array_t category_array_t[int];
        cov_array_t cov_array;

        function new();
            
            // 1st For is for Single and Double
            // 2nd For is for Functional Coverage Categories
            for(int i = 0; i < 2; i++) begin
                for (int j = 0; j < 6 ; j++) begin
                    cov_array[i][j] = '{
                        "pp" : 0,
                        "pn" : 0,
                        "np" : 0,
                        "nn" : 0
                    };
                end
            end
            
        endfunction

        function void post_randomize();
            if (rand_count inside {[0:1000]}) begin
                customInput(.cstm_d_exp_b(0),
                            .cstm_d_mant_b(0),
                            .cstm_s_exp_b(0),
                            .cstm_s_mant_b(0)
                            );
            end
            else if (rand_count inside {[1001:2000]}) begin
                customInput(.cstm_d_exp_a(2046),
                            .cstm_d_exp_b(2046),
                            .cstm_d_mant_a({52{1'b1}}),
                            .cstm_d_mant_b({52{1'b1}}),
                            .cstm_s_exp_a(254),
                            .cstm_s_exp_b(254),
                            .cstm_s_mant_a({23{1'b1}}),
                            .cstm_s_mant_b({23{1'b1}})
                            );
            end
            else if (rand_count inside {[2001:3000]}) begin
                customInput(.cstm_d_exp_a(2046),
                            .cstm_d_mant_a({52{1'b1}}),
                            .cstm_s_exp_a(254),
                            .cstm_s_mant_a({23{1'b1}})
                            );
            end
            else if (rand_count inside {[3001:4000]}) begin
                customInput(.cstm_d_exp_a(2046),
                            .cstm_d_exp_b(0),
                            .cstm_d_mant_a({52{1'b1}}),
                            .cstm_d_mant_b(0),
                            .cstm_s_exp_a(254),
                            .cstm_s_exp_b(0),
                            .cstm_s_mant_a({23{1'b1}}),
                            .cstm_s_mant_b(0)
                            );
            end
            else if (rand_count inside {[4001:5000]}) begin
                customInput(.cstm_d_exp_a(0),
                            .cstm_d_exp_b(0),
                            .cstm_d_mant_a(0),
                            .cstm_d_mant_b(0),
                            .cstm_s_exp_a(0),
                            .cstm_s_exp_b(0),
                            .cstm_s_mant_a(0),
                            .cstm_s_mant_b(0)
                            );
            end
            else begin
                customInput();
            end

            rand_count++;
            rand_count = rand_count % TESTNUM;
            
        endfunction

        function void customInput(  bit [10:0] cstm_d_exp_a = $urandom_range(2046),
                                    bit [10:0] cstm_d_exp_b = $urandom_range(2046),
                                    bit [51:0] cstm_d_mant_a = 1,
                                    bit [51:0] cstm_d_mant_b = 1,
                                    bit [22:0] cstm_s_mant_a = $urandom,
                                    bit [22:0] cstm_s_mant_b = $urandom,
                                    bit [ 7:0] cstm_s_exp_a = $urandom_range(254),
                                    bit [ 7:0] cstm_s_exp_b = $urandom_range(254)
                                    );

            if (isDouble) begin
                exp_a = cstm_d_exp_a;
                exp_b = cstm_d_exp_b;
                mant_a = (cstm_d_mant_a == 1) ? mant_a : cstm_d_mant_a; 
                mant_b = (cstm_d_mant_b == 1) ? mant_b : cstm_d_mant_b; 
                op_a = {sign_a, exp_a, mant_a}; 
                op_b = {sign_b, exp_b, mant_b}; 
                b_doubleA = {sign_a, exp_a, mant_a};
                b_doubleB = {sign_b, exp_b, mant_b};
            end
            else begin
                s_mant_a = cstm_s_mant_a; 
                s_mant_b = cstm_s_mant_b; 
                s_exp_a  = cstm_s_exp_a;
                s_exp_b  = cstm_s_exp_b;
                op_a                = {32'd0, sign_a, s_exp_a, s_mant_a};
                op_b                = {32'd0, sign_b, s_exp_b, s_mant_b};
                b_singleA           = {sign_a, 3'd0 ,s_exp_a, s_mant_a, 29'd0};
                b_singleB           = {sign_b, 3'd0 ,s_exp_b, s_mant_b, 29'd0};
            end
        
        endfunction

        function void sample();
            
            normnegA = isDouble ? ( sign_a && (~&b_doubleA[62:52]) && (|b_doubleA[51:0]))        : ( sign_a && (~&b_singleA[62:52]) && (|b_singleA[51:0]));
            normposA = isDouble ? (!sign_a && (~&b_doubleA[62:52]) && (|b_doubleA[51:0]))        : (!sign_a && (~&b_singleA[62:52]) && (|b_singleA[51:0]));
            mostnegA = isDouble ? ( sign_a && (b_doubleA[62:52] == 2046) && (&b_doubleA[51:0]))  : ( sign_a && (b_singleA[62:52] == 254) && (&b_singleA[51 -: 23]));
            mostposA = isDouble ? (!sign_a && (b_doubleA[62:52] == 2046) && (&b_doubleA[51:0]))  : (!sign_a && (b_singleA[62:52] == 254) && (&b_singleA[51 -: 23]));
            zeronegA = isDouble ? ( sign_a && (~|b_doubleA[62:52]) && (~|b_doubleA[51:0]))       : ( sign_a && (~|b_singleA[62:52]) && (~|b_singleA[51 -: 23]));
            zeroposA = isDouble ? (!sign_a && (~|b_doubleA[62:52]) && (~|b_doubleA[51:0]))       : (!sign_a && (~|b_singleA[62:52]) && (~|b_singleA[51 -: 23]));

            normnegB = isDouble ? ( sign_b && (~&b_doubleB[62:52]) && (|b_doubleB[51:0]))        : ( sign_b && (~&b_singleB[62:52]) && (|b_singleB[51:0]));
            normposB = isDouble ? (!sign_b && (~&b_doubleB[62:52]) && (|b_doubleB[51:0]))        : (!sign_b && (~&b_singleB[62:52]) && (|b_singleB[51:0]));
            mostnegB = isDouble ? ( sign_b && (b_doubleB[62:52] == 2046) && (&b_doubleB[51:0]))  : ( sign_b && (b_singleB[62:52] == 254) && (&b_singleB[51 -: 23]));
            mostposB = isDouble ? (!sign_b && (b_doubleB[62:52] == 2046) && (&b_doubleB[51:0]))  : (!sign_b && (b_singleB[62:52] == 254) && (&b_singleB[51 -: 23]));
            zeronegB = isDouble ? ( sign_b && (~|b_doubleB[62:52]) && (~|b_doubleB[51:0]))       : ( sign_b && (~|b_singleB[62:52]) && (~|b_singleB[51 -: 23]));
            zeroposB = isDouble ? (!sign_b && (~|b_doubleB[62:52]) && (~|b_doubleB[51:0]))       : (!sign_b && (~|b_singleB[62:52]) && (~|b_singleB[51 -: 23]));
            
            cov_array[isDouble][0]["pp"] += normposA && normposB;
            cov_array[isDouble][0]["pn"] += normposA && normnegB;
            cov_array[isDouble][0]["np"] += normnegA && normposB;
            cov_array[isDouble][0]["nn"] += normnegA && normnegB;

            cov_array[isDouble][1]["pp"] += normposA && zeroposB;
            cov_array[isDouble][1]["pn"] += normposA && zeronegB;
            cov_array[isDouble][1]["np"] += normnegA && zeroposB;
            cov_array[isDouble][1]["nn"] += normnegA && zeronegB;

            cov_array[isDouble][2]["pp"] += mostposA && mostposB;
            cov_array[isDouble][2]["pn"] += mostposA && mostnegB;
            cov_array[isDouble][2]["np"] += mostnegA && mostposB;
            cov_array[isDouble][2]["nn"] += mostnegA && mostnegB;

            cov_array[isDouble][3]["pp"] += mostposA && normposB;
            cov_array[isDouble][3]["pn"] += mostposA && normnegB;
            cov_array[isDouble][3]["np"] += mostnegA && normposB;
            cov_array[isDouble][3]["nn"] += mostnegA && normnegB;

            cov_array[isDouble][4]["pp"] += mostposA && zeroposB;
            cov_array[isDouble][4]["pn"] += mostposA && zeronegB;
            cov_array[isDouble][4]["np"] += mostnegA && zeroposB;
            cov_array[isDouble][4]["nn"] += mostnegA && zeronegB;

            cov_array[isDouble][5]["pp"] += zeroposA && zeroposB;
            cov_array[isDouble][5]["pn"] += zeroposA && zeronegB;
            cov_array[isDouble][5]["np"] += zeronegA && zeroposB;
            cov_array[isDouble][5]["nn"] += zeronegA && zeronegB;

        endfunction

        function void GetExpected(  output bit x_gt,
                                    output bit x_lt,
                                    output bit x_eq);
            
            bit eq_cond;
            bit pnzero_cond;        // Positive and Negative Zero is Equal
            bit gt_cond;
            bit lt_cond;

            doubleA = $bitstoreal(op_a);
            doubleB = $bitstoreal(op_b);
            singleA = $bitstoreal({sign_a, 3'd0 ,s_exp_a, s_mant_a, 29'd0});
            singleB = $bitstoreal({sign_b, 3'd0 ,s_exp_b, s_mant_b, 29'd0});

            pnzero_cond = ( isDouble && ~|b_doubleA[62:0] && ~|b_doubleB[62:0]) || 
                          (!isDouble && ~|b_singleA[62:0] && ~|b_singleA[62:0]);  
            eq_cond = (isDouble && (b_doubleA == b_doubleB)) || (!isDouble && (b_singleA == b_singleB)) || pnzero_cond;
            gt_cond = (isDouble && (doubleA  > doubleB)) || (!isDouble && (singleA  > singleB));
            lt_cond = (isDouble && (doubleA  < doubleB)) || (!isDouble && (singleA  < singleB));

            if (eq_cond) begin
                x_gt = 0;
                x_lt = 0;
                x_eq = 1;
            end
            else if (gt_cond) begin
                x_gt = 1;
                x_lt = 0;
                x_eq = 0;
            end
            else if (lt_cond) begin
                x_gt = 0;
                x_lt = 1;
                x_eq = 0;
            end
            
        endfunction

        function void print_cover();
            
            int file = $fopen("coverage_report/fp_magcomp_cov.txt");
            ass_array_t array_buf;

            
            for (int i = 0; i < 2; i++) begin
                if(i) $fdisplay(file, "COVERAGE: Double");
                else  $fdisplay(file, "COVERAGE: Single");
                for (int j = 0; j < 6; j++) begin
                    if      (j == 0) $fdisplay(file, "Normal-Normal");
                    else if (j == 1) $fdisplay(file, "Normal-Zero");
                    else if (j == 2) $fdisplay(file, "CornerCase-CornerCase");
                    else if (j == 3) $fdisplay(file, "CornerCase-Normal");
                    else if (j == 4) $fdisplay(file, "CornerCase-Zero");
                    else if (j == 5) $fdisplay(file, "Zero-Zero");
                    
                    array_buf = cov_array[i][j];

                    foreach(array_buf[KEY]) begin
                        $fdisplay(file, "%s = %d", KEY, array_buf[KEY]);
                    end

                    $fdisplay(file);
                end
            end

            $fclose(file);
            
        endfunction

        function bit isCovered(int min_cover = MIN_COVER);
            
            category_array_t cat_array_buf;
            ass_array_t ass_array_buf;
            int zerocov_count = 0;

            for (int i = 0; i < 2; i++ ) begin
                cat_array_buf = cov_array[i];
                foreach(cat_array_buf[COMB]) begin
                    ass_array_buf = cat_array_buf[COMB];
                    foreach(ass_array_buf[KEYS]) begin
                        if (ass_array_buf[KEYS] < min_cover) zerocov_count++;
                    end
                end
            end

            return zerocov_count != 0;
            
        endfunction

        function bit isAlmostEqual(real a, real b, real epsilon = EPSILON);
            
            real diff = (a > b) ? (a - b) : (b - a);

            if (diff <= epsilon)
                return 1;
            else
                return 0;

        endfunction

    endclass //className

endpackage