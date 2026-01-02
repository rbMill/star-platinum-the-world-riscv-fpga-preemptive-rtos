package param;

    // Integer Parameters

    `ifdef B106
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
    localparam RMWIDTH      = 3;                            // Guard, Round, Sticky Bit
    localparam EFF_WIDTH    = MWIDTH + GRSWIDTH;            // FULL_WIDTH without MSB (Carry) and Sticky Bit 
    localparam SWIDTH       = $clog2(EFF_WIDTH);            // Shift Width of the Effective Width
    localparam FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH;        // Width of the Unnormalized Input

    localparam real EPSILON = 1.11e-16;

    // Test Number and Coverage Parameters
    `ifdef SIMPLE_TEST
        localparam TESTNUM      = 2**15;
        localparam MIN_COVER    = 50;
    `elsif MEDIUM_TEST
        localparam TESTNUM      = 2**15;
        localparam MIN_COVER    = 500;
    `else
        localparam TESTNUM      = 2**20;
        localparam MIN_COVER    = 2**20;
    `endif
endpackage