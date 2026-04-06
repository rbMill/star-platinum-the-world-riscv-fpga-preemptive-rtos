package param;

    // Integer Parameters

    `ifdef B108
        parameter DWIDTH = 108;
    `elsif B106
        parameter DWIDTH = 106;
    `elsif B64
        parameter DWIDTH = 64;
    `elsif B56
        parameter DWIDTH = 56;
    `elsif B53
        parameter DWIDTH = 53;
    `elsif B52
        parameter DWIDTH = 52;
    `elsif B33
        parameter DWIDTH = 33;
    `elsif B17
        parameter DWIDTH = 17;
    `elsif B16
        parameter DWIDTH = 16;
    `elsif B12
        parameter DWIDTH = 12;
    `elsif B11
        parameter DWIDTH = 11;
    `elsif B4
        parameter DWIDTH = 4;
    `elsif B1
        parameter DWIDTH = 1;
    `else
        parameter DWIDTH = 32;
    `endif

    localparam  INT_SWIDTH = $clog2(DWIDTH);

    // Floating Point Parameters
    `ifdef MUL
        parameter FACTOR   = 2;
    `else
        parameter FACTOR   = 1;
    `endif
    localparam MWIDTH       = 52*FACTOR;                    // Double Precision Mantissa Width                         
    localparam SM_WIDTH     = 23*FACTOR;                    // Single Precision Mantissa Width                 
    localparam EWIDTH       = 11;                           // Double Precision Exponent Width
    localparam GRSWIDTH     = 3;                            // Guard, Round, Sticky Bit
    localparam RMWIDTH      = 3;                            // Rounding Mode Width
    localparam EFF_WIDTH    = MWIDTH + GRSWIDTH;            // Hidden Bit, Mantissa, Guard, Round Bits
    localparam SWIDTH       = $clog2(EFF_WIDTH);            // Shift Width of the Effective Width
    localparam FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH;        // Carry, Hidden Bit, Mantissa, GRS

    localparam real EPSILON = 1.11e-16;

    // Test Number and Coverage Parameters
    `ifdef VERILATOR
        `ifdef DIFF_TEST
            localparam TESTNUM      = 2**20;
            localparam MIN_COVER    = 2**10;
        `elsif INT_DIFF_TEST
            localparam TESTNUM      = 2**24;
            localparam MIN_COVER    = 2**10;
        `elsif MEDIUM_TEST
            localparam TESTNUM      = 2**19;
            localparam MIN_COVER    = 50;
        `elsif TRIAL_TEST
            localparam TESTNUM      = 2**10;
            localparam MIN_COVER    = 1;
        `else
            localparam TESTNUM      = 2**15;
            localparam MIN_COVER    = 10;
        `endif
    `else
        localparam TESTNUM      = 2**16;
        localparam MIN_COVER    = 50;
    `endif

    // INT32 Corner Cases
    localparam int SV_INT32_MAX = 2**31 - 1;
    localparam int SV_INT32_MIN = -2**31;

    // 64-BIT SINGLE Constants
    localparam S_MOSTPOS = 'h7F7F_FFFF;
    localparam S_MOSTNEG = 'hFF7F_FFFF;
    localparam S_POS_ZERO = 'h0000_0000;
    localparam S_NEG_ZERO = 'h8000_0000;
    localparam S_POS_SUBNORM_L = 'h0000_0001;
    localparam S_NEG_SUBNORM_L = 'h8000_0001;
    localparam S_POS_SUBNORM_H = 'h007F_FFFF;
    localparam S_NEG_SUBNORM_H = 'h807F_FFFF;
    localparam S_POS_INF = 'h7F80_0000;
    localparam S_NEG_INF = 'hFF80_0000;

    // DOUBLE Constants
    localparam bit [63:0] D_MOSTPOS = 64'h7FEF_FFFF_FFFF_FFFF;
    localparam bit [63:0] D_MOSTNEG = 64'hFFEF_FFFF_FFFF_FFFF;
    localparam bit [63:0] D_POS_ZERO = 64'h0000_0000_0000_0000;
    localparam bit [63:0] D_NEG_ZERO = 64'h8000_0000_0000_0000;
    localparam bit [63:0] D_POS_SUBNORM_L = 64'h0000_0000_0000_0001;
    localparam bit [63:0] D_NEG_SUBNORM_L = 64'h8000_0000_0000_0001;
    localparam bit [63:0] D_POS_SUBNORM_H = 64'h000F_FFFF_FFFF_FFFF;
    localparam bit [63:0] D_NEG_SUBNORM_H = 64'h800F_FFFF_FFFF_FFFF;
    localparam bit [63:0] D_POS_INF = 64'h7FF0_0000_0000_0000;
    localparam bit [63:0] D_NEG_INF = 64'hFFF0_0000_0000_0000;

endpackage
