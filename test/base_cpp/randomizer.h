#ifndef RANDOMIZER_H
#define RANDOMIZER_H

#include <random>
#include <bitset>
#include <string>
#include <cstring>
#include <iostream>
#include <limits>
#include "convert.h"


using namespace std;

class randomizer : public convert
{
public:
    randomizer();
    randomizer(unsigned seed);

    // Storage Variables to be used in checking the result of an operation
    static float                   singleA;
    static float                   singleB;
    static double                  doubleA;
    static double                  doubleB;
    static int                     intA;
    static int                     intB;

    // Used to generate the sign of the random floats, and doubles
    static int                     signA;
    static int                     signB;
    
    // These are inputted to the Device Under Test
    static unsigned int            ctrl;
    static unsigned int            rm;
    static unsigned long           op_a;
    static unsigned long           op_b;

    static unsigned                seed;

    /* 
        INPUT RANDOMIZER FUNCTIONS
        - can be used to generate user-defined inputs by passing to its arguments
    */

    static void         GenSingle(float singleA_i, float singleB_i);
    static void         GenDouble(double doubleA_i, double doubleB_i);
    static void         GenInt(int intA_i = int_rndm(gen32), int intB_i = int_rndm(gen32));
    static void         GenInput(unsigned ctrl_i = ctrl_rndm(gen32), unsigned rm_i = rm_rndm(gen32),
                                int intA_i = int_rndm(gen32), int intB_i = int_rndm(gen32),
                                bool signA_i = sign_rndm(gen32), bool signB_i = sign_rndm(gen32),
                                float singleA_i = (which_rndm(gen32) ? signA*s_rndm1(gen32) : signA*s_rndm2(gen32)), 
                                float singleB_i = (which_rndm(gen32) ? signB*s_rndm1(gen32) : signB*s_rndm2(gen32)),
                                double doubleA_i = (which_rndm(gen32) ? signA*d_rndm1(gen32) : signA*d_rndm2(gen32)), 
                                double doubleB_i = (which_rndm(gen32) ? signA*d_rndm1(gen32) : signA*d_rndm2(gen32)));

    // Function to check if a number is within a specified range
    template <typename T>
    static bool inRange(T value, T min, T max){
        if(max > min) {
            return (value >= min && value <= max);
        }
        else {
            return (value >= max && value <= min);
        }
    };

protected:

    // Randomizer Engines
    static thread_local mt19937     gen32;
    static thread_local mt19937_64  gen64;

    // Randomizers
    static thread_local uniform_real_distribution<float>s_rndm1;
    static thread_local uniform_real_distribution<float>s_rndm2;
    static thread_local uniform_real_distribution<double>d_rndm1;
    static thread_local uniform_real_distribution<double>d_rndm2;
    static thread_local uniform_int_distribution<int>which_rndm;
    static thread_local uniform_int_distribution<unsigned int>ctrl_rndm;
    static thread_local uniform_int_distribution<unsigned int>rm_rndm;
    static thread_local uniform_int_distribution<int>int_rndm;
    static thread_local uniform_int_distribution<int>sign_rndm;

};

#endif