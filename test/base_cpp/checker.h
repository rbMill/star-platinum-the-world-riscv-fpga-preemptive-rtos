#ifndef CHECKER_H
#define CHECKER_H

#include "randomizer.h"
#include <functional>
#include <typeinfo>
#include <cfenv>

class checker : public randomizer
{
public:
    checker();
    ~checker();
    
    virtual bool IsCorrect(unsigned long int dut_out);
    static float Single64ToSingle32(long unsigned int single_i);
    static int   SetRoundMode();
    static void  ResetRoundMode();

    static int orig_rm;

    template <typename T>
    static T addition(T x, T y){
        return x+y;
    }

    template <typename T>
    static T subtraction(T x, T y){
        return x-y;
    }

    template <typename T>
    static T multiply(T x, T y){
        return x*y;
    }

    template <typename T>
    static T divide(T x, T y){
        return x/y;
    }

protected:
    enum rm_t{
        RNE,
        RTZ,
        RDN,
        RUP,
        RMM
    };

};

#endif