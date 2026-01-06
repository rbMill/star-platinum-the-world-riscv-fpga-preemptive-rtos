#ifndef RANDOMIZER_H
#define RANDOMIZER_H

#include <random>
#include <bitset>
#include <string>
#include <cstring>
#include <iostream>
#include <limits>

using namespace std;

class randomizer
{
public:
    randomizer();
    randomizer(unsigned seed);

    static float                   singleA;
    static float                   singleB;
    static string                  singleA_bitstr;
    static string                  singleB_bitstr;
    static double                  doubleA;
    static double                  doubleB;
    static int                     intA;
    static int                     intB;
    static int                     signA;
    static int                     signB;

    static unsigned int            ctrl;
    static unsigned int            rm;

    static unsigned long           op_a;
    static unsigned long           op_b;
    static string                  op_a_bitstr;
    static string                  op_b_bitstr;

    static unsigned                seed;

    static void         GenSingle(float singleA_i, float singleB_i);
    static string       ConvertFloatToBitStr(float float_i);
    static void         GenDouble(double doubleA_i, double doubleB_i);
    static string       ConvertDoubleToBitStr(double double_i);
    static void         GenInt(int intA_i = int_rndm(gen32), int intB_i = int_rndm(gen32));
    static void         GenInput(unsigned ctrl_i = ctrl_rndm(gen32), unsigned rm_i = rm_rndm(gen32),
                                int intA_i = int_rndm(gen32), int intB_i = int_rndm(gen32),
                                bool signA_i = sign_rndm(gen32), bool signB_i = sign_rndm(gen32),
                                float singleA_i = (which_rndm(gen32) ? signA*s_rndm1(gen32) : signA*s_rndm2(gen32)), 
                                float singleB_i = (which_rndm(gen32) ? signB*s_rndm1(gen32) : signB*s_rndm2(gen32)),
                                double doubleA_i = (which_rndm(gen32) ? signA*d_rndm1(gen32) : signA*d_rndm2(gen32)), 
                                double doubleB_i = (which_rndm(gen32) ? signA*d_rndm1(gen32) : signA*d_rndm2(gen32)));
    static int          HexToInt(string hex_str);
    static long long    HexToLongLong(string hex_str);
    static float        HexToFloat(string hex_str);
    static double       HexToDouble(string hex_str);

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

    static thread_local mt19937     gen32;
    static thread_local mt19937_64  gen64;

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