#include "uni_addsub_checker.h"

uni_addsub_checker::uni_addsub_checker(){

}

bool uni_addsub_checker::IsCorrect(unsigned long int dut_out){

    switch (ctrl)
    {
    case INT_ADD:
        return (addition(intA, intB) == (int)dut_out);

    case INT_SUB:
        return (subtraction(intA, intB) == (int)dut_out);

    case FPS_ADD:{
        fesetround(SetRoundMode());
        return (addition(singleA, singleB) == (int)dut_out);
    }

    case FPS_SUB:{
        fesetround(SetRoundMode());
        return (subtraction(singleA, singleB) == (int)dut_out);
    }

    case FPD_ADD:{
        fesetround(SetRoundMode());
        return (addition(doubleA, doubleB) == (int)dut_out);
    }

    case FPD_SUB:{
        fesetround(SetRoundMode());
        return (subtraction(doubleA, doubleB) == (int)dut_out);
    }
    
    default:
        printf("INVALID CTRL \n");
        break;
    }

    ResetRoundMode();

}