#include "checker.h"

int checker::orig_rm;

checker::checker(){
    orig_rm = fegetround(); 
}
checker::~checker(){
    ResetRoundMode();
}

bool checker::IsCorrect(unsigned long int dut_out){
    return false; 
}

float checker::Single64ToSingle32(long unsigned int single_i){
    string bitstring64  = bitset<64>(single_i).to_string();
    string bitstring32  = bitstring64[0] + bitstring64.substr(4, 8) + bitstring64.substr(12, 23);
    uint32_t int_rep    = stoul(bitstring32, nullptr, 2);
    float f_val;
    memcpy(&f_val, &int_rep, sizeof(f_val));
    return f_val;
}

int checker::SetRoundMode(){
    switch (rm)
    {
    case RNE:
        return FE_TONEAREST;
    
    case RTZ:
        return FE_TOWARDZERO;
    
    case RDN:
        return FE_DOWNWARD;
    
    case RUP:
        return FE_UPWARD;

    case RMM:
        return FE_TONEAREST;
    
    default:{
        printf("INVALID ROUNDING MODE\n");
        return FE_TONEAREST;
    }
    }
}

void checker::ResetRoundMode(){
    fesetround(orig_rm);
}