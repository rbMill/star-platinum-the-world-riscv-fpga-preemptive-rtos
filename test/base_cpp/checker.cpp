#include "checker.h"

int checker::orig_rm;

checker::checker(){
    orig_rm = fegetround(); 
    cout << "Orig RM: " << orig_rm << endl;
}
checker::~checker(){
    ResetRoundMode();
}

bool checker::IsCorrect(unsigned long dut_out){
    return false; 
}

int checker::SetRoundMode(){
    switch (rm)
    {
    case RNE:{
        // 0
        return FE_TONEAREST;
    }
    
    case RTZ:{
        // 3072
        return FE_TOWARDZERO;
    }
    
    case RDN:{
        // 1024
        return FE_DOWNWARD;
    }
    
    case RUP:{
        // 2048
        return FE_UPWARD;
    }
    
    case RMM:{
        // cout << FE_TONEAREST << endl;
        return FE_TONEAREST;
    }
    
    default:{
        printf("INVALID ROUNDING MODE\n");
        return FE_TONEAREST;
    }
    }
}

void checker::ResetRoundMode(){
    fesetround(orig_rm);
}