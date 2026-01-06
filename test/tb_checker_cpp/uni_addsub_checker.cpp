#include "uni_addsub_checker.h"

uni_addsub_checker::uni_addsub_checker(){}
uni_addsub_checker::~uni_addsub_checker(){}

bool uni_addsub_checker::IsCorrect(unsigned long int dut_out){

    bool isCorrect = false;

    switch (ctrl)
    {
    case INT_ADD:
        return (addition(intA, intB) == (int)dut_out);

    case INT_SUB:
        return (subtraction(intA, intB) == (int)dut_out);

    case FPS_ADD:{
        cout << "Is Successful: " << fesetround(SetRoundMode()) << endl;
        isCorrect = (addition(singleA, singleB) == (int)dut_out);
        break;
    }

    case FPS_SUB:{
        cout << "Is Successful: " << fesetround(SetRoundMode()) << endl;
        isCorrect = (subtraction(singleA, singleB) == (int)dut_out);
        break;
    }

    case FPD_ADD:{
        cout << "Is Successful: " << fesetround(SetRoundMode()) << endl;
        isCorrect = (addition(doubleA, doubleB) == (int)dut_out);
        break;
    }

    case FPD_SUB:{
        cout << "Is Successful: " << fesetround(SetRoundMode()) << endl;
        isCorrect = (subtraction(doubleA, doubleB) == (int)dut_out);
        break;
    }
    
    default:
        printf("INVALID CTRL \n");
        return false;
        break;
    }

    ResetRoundMode();
    return isCorrect;

}