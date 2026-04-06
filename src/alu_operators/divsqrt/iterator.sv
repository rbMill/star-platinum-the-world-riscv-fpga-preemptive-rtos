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
    input   logic                               isRem_i,
    input   logic                               isInt_i,
    input   logic                               int_sign_i,
    output  logic [  0 :   -(MWIDTH+GRS_WIDTH)] quo_o,
    output  logic                               int_iter_done_o,
    output  logic                               done_o
);

    // CORRECTOR SIGNALS
    logic                              correction_busy;
    logic                              correction_done;
    logic [ 0 :   -(MWIDTH+GRS_WIDTH)] corrector_quo;
    logic [ 1 : -2*(MWIDTH+GRS_WIDTH)] rem;

    // MULTIPLIER SIGNALS
    logic [ 1 : -2*(MWIDTH+GRS_WIDTH)] num_prod;
    logic [ 1 : -2*(MWIDTH+GRS_WIDTH)] den_prod;
    logic [ 0 :   -(MWIDTH+GRS_WIDTH)] num_reg;
    logic [ 0 :   -(MWIDTH+GRS_WIDTH)] den_reg;

    // NORMALIZED (FP) / UNNORMALIZED (INT) NUMERATOR & DENOMINATOR REGISTERS 
    logic [ 0 : -(MWIDTH+GRS_WIDTH)] norm_num;
    logic [ 0 : -(MWIDTH+GRS_WIDTH)] norm_den;

    // DONE SIGNALS
    logic div_iter_done;
    logic int_iter_done_net;

    // INITIAL APPROXIMATION SIGNALS
    logic [11:0] approx;        // NET
    logic [11:0] lut_approx;    // REG

    // COEFFICIENT SIGNALS
    logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff;
    logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff;

    // COMPENSATOR SIGNALS
    logic [ 2:                     0] mul_mode;
    logic [ 2:                     0] whichQuo;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] nummul53_24;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] nummul54_25;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] denmul53_24;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] denmul55_26;

    // REMAINDER COMPARISON SIGNALS
    logic num_lt;
    logic num_eq;
    logic den_lt;
    logic den_eq;
    logic comp3_lt;
    logic comp3_eq;

    // ITERATION DONE LOGIC
    assign int_iter_done_net = ~ctrl_i[2] && (state_i == 3);
    assign div_iter_done     = ( (ctrl_i == 6) && (state_i == 4)) || 
                               ( (ctrl_i == 4) && (state_i == 3)) || 
                                  int_iter_done_net;

    always_ff @( posedge clk or negedge rst_n ) begin : NORMALIZED_NUM_DEN
        if (!rst_n) begin
            norm_num <= 0;
            norm_den <= 0;
        end
        else if (!valid_i) begin
            norm_num <= 0;
            norm_den <= 0;
        end
        else if (state_i == 0) begin
            norm_num <= numshift_i;
            norm_den <= denshift_i;
        end
        else if (int_iter_done_net) begin
            norm_num <= opa_i;
            norm_den <= opb_i;
        end
    end

    /********************************************************************
                       START OF INITIAL APPROXIMATION
    ********************************************************************/

    divsqrt_lut lut (   .index_i(denshift_i[-2 -: 8]),
                        .isDiv_i(isDiv_i),
                        .approx_o(approx));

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

    coeff #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) coeff (
        .isDiv_i(isDiv_i),
        .mode_i(mul_mode),
        .state_i(state_i),
        .approx_i(lut_approx),
        .den_i(norm_den),
        .den_reg_i(den_reg),
        .num_coeff_o(num_coeff),
        .den_coeff_o(den_coeff)
    );

    compensator #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) compensator (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .isInt_i(isInt_i),                  
        .isDouble_i(isDouble_i),            
        .store_den_i(state_i == 1),
        .iter_done_i(div_iter_done),
        .denorm_done_i(denorm_done_i),
        .whichQuo_i(whichQuo),
        .mode_i(mul_mode),
        .num_i(norm_num),
        .den_i(norm_den),
        .nummul53_24_o(nummul53_24),
        .nummul54_25_o(nummul54_25),
        .denmul53_24_o(denmul53_24),
        .denmul55_26_o(denmul55_26)
    );

    // NUMERATOR MULTIPLIER / 1ST COMPARATOR
    num_mul #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH)
    ) num_mul (
        .whichQuo_i(whichQuo),
        .mode_i(mul_mode),
        .mul_ai(num_coeff), 
        .mul_bi(num_reg), 
        .add_ai(nummul53_24),
        .add_bi(nummul54_25),
        .rem_i(rem), 
        .out_o(num_prod),
        .lt_o(num_lt),
        .eq_o(num_eq)
    );

    // DENOMINATOR MULTIPLIER / 2ND COMPARATOR
    den_mul #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH)
    ) den_mul (
        .whichQuo_i(whichQuo),
        .mode_i(mul_mode),                 
        .mul_ai(den_coeff), 
        .mul_bi(den_reg), 
        .add_ai(denmul53_24),
        .add_bi(denmul55_26),
        .rem_i(rem),                  
        .out_o(den_prod),
        .lt_o(den_lt),
        .eq_o(den_eq)
    );

    // THIRD COMPARATOR

    nonmul_comp #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH)
    ) third_comparator (
        .rem_i(rem),
        .whichQuo_i(whichQuo),
        .den53_24_i(denmul53_24[-53: -2*(MWIDTH+GRS_WIDTH)]),
        .den54_25_i(nummul54_25[-53: -2*(MWIDTH+GRS_WIDTH)]),
        .den55_26_i(denmul55_26[-53: -2*(MWIDTH+GRS_WIDTH)]),
        .lt_o(comp3_lt),
        .eq_o(comp3_eq)
    );

    corr_ctrl #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) corrector (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .isDouble_i(isDouble_i),
        .denorm_done_i(denorm_done_i),
        .iter_done_i(div_iter_done),
        .isInt_i(isInt_i),
        .isRem_i(isRem_i),
        .int_sign_i(int_sign_i),
        .remLT_i({comp3_lt, den_lt, num_lt}),
        .remEQ_i({comp3_eq, den_eq, num_eq}),
        .intquo_i(numshift_i),
        .unnorm_den_i(norm_den),
        .quo_i(num_prod[0 : -(MWIDTH+GRS_WIDTH)]),
        .rem_i(num_prod),
        .rem_o(rem),                                
        .quo_o(corrector_quo),
        .mode_o(mul_mode),
        .whichQuo_o(whichQuo),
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
        else if (state_i == 0 || denorm_done_i) begin
            num_reg <= numshift_i;
        end
        else if (div_iter_done &&  isDouble_i) begin
            num_reg <= {num_prod[0 : -(MWIDTH)], 3'b000};
        end
        else if (div_iter_done && !isDouble_i) begin
            num_reg <= {num_prod[0 : -24], 3'b000, 29'd0};
        end
        else if (correction_busy && isInt_i) begin          // For Getting Quo*Den (Mode 2)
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
        else if (state_i == 0 || denorm_done_i) begin
            den_reg <= denshift_i;
        end
        else if (div_iter_done &&  isDouble_i) begin
            den_reg <= {num_prod[0 : -(MWIDTH)], 3'b000};
        end
        else if (div_iter_done && !isDouble_i) begin
            den_reg <= {num_prod[0 : -24], 3'b000, 29'd0};
        end
        else if (correction_busy && isInt_i) begin          // For Getting Quo*Den (Mode 2)
            den_reg <= opb_i;
        end
        else if (!correction_busy) begin
            den_reg <= den_prod[0 : -(MWIDTH+GRS_WIDTH)];
        end
    end

    /********************************************************************
                        END OF NUM AND DEN REGISTERS
    ********************************************************************/
    
    /********************************************************************
                            START OF OUTPUT LOGIC
    ********************************************************************/

    // INTEGER ITERATION DONE SIGNAL TO DENORMALIZE INTEGERS BEFORE CORRECTION
    always_ff @( posedge clk or negedge rst_n ) begin : INT_ITER_DONE_REG_OUTPUT
        if (!rst_n) begin
            int_iter_done_o <= 0;
        end
        else if (!valid_i) begin
            int_iter_done_o <= 0;
        end
        else begin
            int_iter_done_o <= int_iter_done_net;
        end
    end

    // QUOTIENT / REMAINDER OUTPUT (To Normalizer or Outside Uni DivSqrt)
    assign quo_o  = corrector_quo; 

    // DONE SIGNAL
    assign done_o = correction_done;

    /********************************************************************
                             END OF OUTPUT LOGIC
    ********************************************************************/

endmodule
