package typedefs;

    typedef enum logic [2:0] { RNE, RTZ, RDN, RUP, RMM } rm_t;
    typedef enum logic [2:0] { LT, LTU, GTEQ, GTEQU, EQ, NEQ, MIN, MAX} icomp_ctrl_t;
    typedef enum logic [2:0] { XOR, OR, AND, SLL, SRL, SRA, NOP1, NOP2} logop_ctrl_t;
    
    // For Floating Point TB
    typedef int ass_array_t[string];
    typedef ass_array_t category_array_t[int];
    typedef category_array_t cov_array_t[int];

    typedef int iass_array_t[int];
    typedef iass_array_t icategory_array_t[int];
    typedef icategory_array_t icov_array_t[int];
    
endpackage