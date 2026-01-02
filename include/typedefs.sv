package typedefs;

    typedef enum logic [2:0] { RNE, RTZ, RDN, RUP, RMM } rm_t;
    typedef enum logic [2:0] { LT, LTU, GTEQ, GTEQU, EQ, NEQ, MIN, MAX} icomp_ctrl_t;
    
    // For TB

endpackage