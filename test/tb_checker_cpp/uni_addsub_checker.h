#ifndef UNI_ADDSUB_CHECKER_H
#define UNI_ADDSUB_CHECKER_H

#include "../test/base_cpp/checker.h"
#include <cfenv>

#pragma STDC FENV_ACCESS ON

class uni_addsub_checker : public checker
{

public:
    uni_addsub_checker();
    virtual ~uni_addsub_checker();

    bool IsCorrect(unsigned long int dut_out) override;

private:
    enum ctrl_t {
        INT_ADD=0,
        INT_SUB=1,
        FPS_ADD=4,
        FPS_SUB=5,
        FPD_ADD=6,
        FPD_SUB=7
    };

};

#endif