module iterator #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 3
)(
    input   logic                               clk,
    input   logic                               rst_n,
    input   logic                               valid_i,
    input   logic                               denorm_done_i,
    input   logic [  2 :                     0] ctrl_i,
    input   logic [  3 :                     0] state_i,
    input   logic [ -1 :                   -53] opa_i,
    input   logic [ -1 :                   -53] opb_i,
    input   logic [  0 :   -(MWIDTH+GRS_WIDTH)] numshift_i,
    input   logic [  0 :   -(MWIDTH+GRS_WIDTH)] denshift_i,
    input   logic                               isDouble_i,
    input   logic                               isDiv_i,
    input   logic                               isInt_i,
    input   logic                               int_sign_i,
    output  logic [  0 :   -(MWIDTH+GRS_WIDTH)] quo_o,
    output  logic [ 31 :                     0] intrem_o,
    output  logic                               int_iter_done_o,
    output  logic                               done_o
);

    logic [  1 : -2*(MWIDTH+GRS_WIDTH)] num_prod;
    logic [  1 : -2*(MWIDTH+GRS_WIDTH)] den_prod;
    logic [  0 :   -(MWIDTH+GRS_WIDTH)] num_reg;
    logic [  0 :   -(MWIDTH+GRS_WIDTH)] den_reg;
    logic [  1 : -2*(MWIDTH+GRS_WIDTH)] rem;
    logic [  0 :   -(MWIDTH+GRS_WIDTH)] corrector_quo;

    logic iter_done;
    logic numshiftEQdenshift;

    always_ff @( posedge clk or negedge rst_n ) begin : NUMSHIFT_EQ_DENSHIFT
        if (!rst_n) begin
            numshiftEQdenshift <= 0;
        end
        else if (!valid_i) begin
            numshiftEQdenshift <= 0;
        end
        else if (state_i == 2) begin
            numshiftEQdenshift <= norm_num == norm_den;
        end
    end

    // assign numshiftEQdenshift   = norm_num == norm_den;
    assign done_o               = correction_done;
    // assign done_o               = correction_done || (numshiftEQdenshift && state_i == 4 && !isInt_i);
    assign intrem_o             = rem;


    // assign iter_done            = ( ((ctrl_i == 6) || !ctrl_i[2]) && (state_i == 4)) || ( ( ctrl_i == 4 ) && ( state_i == 3 ));
    // assign int_iter_done_o      = ~ctrl_i[2] && (state_i == 4);
    // assign quo_o = (isInt_i && (state_i == 4) && !numshiftEQdenshift) ? num_prod[0 : -(MWIDTH+GRS_WIDTH)] : corrector_quo; 

    assign iter_done            = ( (ctrl_i == 6) && (state_i == 4)) || ( ( ~&ctrl_i[2:1] ) && ( state_i == 3 ));
    assign int_iter_done_o      = ~ctrl_i[2] && (state_i == 3);
    // assign quo_o = (isInt_i && (state_i == 3) && !numshiftEQdenshift) ? num_prod[0 : -(MWIDTH+GRS_WIDTH)] : corrector_quo; 
    assign quo_o = (isInt_i && (state_i == 3)) ? num_prod[0 : -(MWIDTH+GRS_WIDTH)] : corrector_quo; 


    logic [ 0 : -(MWIDTH+GRS_WIDTH)] norm_num;
    logic [ 0 : -(MWIDTH+GRS_WIDTH)] norm_den;
    always_ff @( posedge clk or negedge rst_n ) begin : NORMALIZED_NUM_DEN
        if (!rst_n) begin
            norm_num <= 0;
            norm_den <= 0;
        end
        else if (!valid_i) begin
            norm_num <= 0;
            norm_den <= 0;
        end
        else if (state_i == 1) begin
            norm_num <= numshift_i;
            norm_den <= denshift_i;
        end
        else if (int_iter_done_o) begin
            norm_num <= opa_i;
            norm_den <= opb_i;
        end
    end

    logic [ -1 : -53] unnorm_num;
    logic [ -1 : -53] unnorm_den;
    always_ff @( posedge clk or negedge rst_n ) begin : UNNORMALIZED_NUM_DEN
        if (!rst_n) begin
            unnorm_num <= 0;
            unnorm_den <= 0;
        end
        else if (!valid_i) begin
            unnorm_num <= 0;
            unnorm_den <= 0;
        end
        else if (state_i == 1) begin
            unnorm_num <= opa_i;
            unnorm_den <= opb_i;
        end
    end

    /********************************************************************
                       START OF INITIAL APPROXIMATION
    ********************************************************************/

    logic [11:0] approx;
    divsqrt_lut lut (   .index_i(denshift_i[-2 -: 8]),
                        .isDiv_i(isDiv_i),
                        .approx_o(approx));

    logic [11:0] lut_approx;
    always_ff @( posedge clk or negedge rst_n ) begin    : LUT_APPROX_REG
        if (!rst_n) begin
            lut_approx <= 0;
        end
        else if (!valid_i) begin
            lut_approx <= 0;
        end
        else begin
            lut_approx <= approx;
        end
    end

    /********************************************************************
                        END OF INITIAL APPROXIMATION
    ********************************************************************/


    /********************************************************************
                       START OF GOLDSCHMIDT ITERATOR
    ********************************************************************/
    logic isIntM1;

    logic                             getP1;
    logic                             getM1;
    logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff;
    logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff;
    coeff #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) coeff (
        .isDouble_i(isDouble_i),
        .getP1_i(getP1),
        .getM1_i(getM1),
        .isInt_i(isInt_i),
        .isDiv_i(isDiv_i),
        .state_i(state_i),
        .approx_i(lut_approx),
        .den_reg_i(den_reg),
        .quo_reg_i(corrector_quo),
        .num_coeff_o(num_coeff),
        .den_coeff_o(den_coeff)
    );

    logic [ 2:                     0] mul_mode;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den54_25;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den55_26;
    den_sub #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) den_sub (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .isInt_i(isInt_i),
        .int_sign_i(int_sign_i),
        .isDouble_i(isDouble_i),
        .store_den_i(state_i == 2),
        .mode_i(mul_mode),
        .norm_den_i(denshift_i),
        .unnorm_den_i(unnorm_den),
        .den54_25_o(den54_25),
        .den55_26_o(den55_26)
    );

    // NUMERATOR MULTIPLIER
    logic num_lt;
    logic num_eq;
    mod_dadda58 #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH),
        .NUM_MUL(1)
    ) num_mul (
        .isInt_i(isInt_i),
        .isIntM1_i(isIntM1),
        .isDouble_i(isDouble_i),
        .int_sign_i(int_sign_i),
        .mode_i(mul_mode),
        .mul_ai(num_coeff), 
        .mul_bi(num_reg), 
        .num_i(norm_num),
        .den_sub_i(den54_25),
        .quo_i(corrector_quo),
        .rem_i(rem), 
        .out_o(num_prod),
        .lt_o(num_lt),
        .eq_o(num_eq)
    );

    // DENOMINATOR MULTIPLIER
    logic den_lt;
    logic den_eq;
    mod_dadda58 #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH),
        .NUM_MUL(0)
    ) den_mul (
        .isInt_i(isInt_i),
        .isIntM1_i(isIntM1),
        .isDouble_i(isDouble_i),
        .int_sign_i(int_sign_i),
        .mode_i(mul_mode),                 
        .mul_ai(den_coeff), 
        .mul_bi(den_reg), 
        .num_i(norm_num),
        .den_sub_i(den55_26),
        .quo_i(corrector_quo),
        .rem_i(rem),                  
        .out_o(den_prod),
        .lt_o(den_lt),
        .eq_o(den_eq)
    );

    // 3rd Comparator
    logic comp3_lt;
    logic comp3_eq;
    nonmul_comp #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH)
    ) third_comparator (
        .rem_i(rem),
        .den54_25_i(den54_25[-53: -2*(MWIDTH+GRS_WIDTH)]),
        .den55_26_i(den55_26[-53: -2*(MWIDTH+GRS_WIDTH)]),
        .lt_o(comp3_lt),
        .eq_o(comp3_eq)
    );

    logic correction_busy;
    logic correction_done;
    corrector #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) corrector (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .isDouble_i(isDouble_i),
        .remLT_i({comp3_lt, den_lt, num_lt}),
        .remEQ_i({comp3_eq, den_eq, num_eq}),
        .numEQden_i(numshiftEQdenshift),
        .iter_done_i(iter_done),
        .denorm_done_i(denorm_done_i),
        .intquo_i(numshift_i),
        .intquoP1_i(den_coeff),
        .isInt_i(isInt_i),
        .quo_i(num_prod[0 : -(MWIDTH)]),
        .quoP1_M1_i(den_coeff[0 : -(MWIDTH)]),
        .rem_i(num_prod),
        .remP1_M1_i(den_prod),
        .rem_o(rem),
        .quo_o(corrector_quo),
        .mode_o(mul_mode),
        .getP1_o(getP1),
        .getM1_o(getM1),
        .isIntM1_o(isIntM1),
        .busy_o(correction_busy),
        .done_o(correction_done)
    );

    /********************************************************************
                        END OF GOLDSCHMIDT ITERATOR
    ********************************************************************/


    /********************************************************************
                       START OF NUM AND DEN REGISTERS
    ********************************************************************/

    always_ff @( posedge clk or negedge rst_n ) begin    : NUMERATOR_REGISTER
        if (!rst_n) begin
            num_reg <= 0;
        end
        else if (!valid_i) begin
            num_reg <= 0;
        end
        else if (state_i == 0) begin
            num_reg <= numshift_i;
        end
        else if (iter_done) begin
            num_reg <= norm_den;
        end
        else if (correction_busy && isInt_i) begin
            num_reg <= opb_i;
        end
        else if (!correction_busy) begin
            num_reg <=  num_prod[0 : -(MWIDTH+GRS_WIDTH)];
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin    : DENOMINATOR_REGISTER
        if (!rst_n) begin
            den_reg <= 0;
        end
        else if (!valid_i) begin
            den_reg <= 0;
        end
        else if (state_i == 0) begin
            den_reg <= denshift_i;
        end
        else if (iter_done) begin
            den_reg <= norm_den;                                // For the Correction Stage
        end
        else if (correction_busy && isInt_i) begin
            den_reg <= opb_i;
        end
        else if (!correction_busy) begin
            den_reg <= den_prod[0 : -(MWIDTH+GRS_WIDTH)];
        end
    end

    /********************************************************************
                        END OF NUM AND DEN REGISTERS
    ********************************************************************/
    

endmodule