#include "randomizer.h"

// Initializes Randomizer Engines
thread_local mt19937                                        randomizer::gen32{seed};
thread_local mt19937_64                                     randomizer::gen64{seed};

// Initializes Randomizers
thread_local uniform_real_distribution<float>               randomizer::s_rndm1(                                0,  numeric_limits<float>::max()/2.0);
thread_local uniform_real_distribution<float>               randomizer::s_rndm2( numeric_limits<float>::max()/2.0,  numeric_limits<float>::max());
thread_local uniform_real_distribution<double>              randomizer::d_rndm1(                                0,  numeric_limits<double>::max()/2.0);
thread_local uniform_real_distribution<double>              randomizer::d_rndm2(numeric_limits<double>::max()/2.0,  numeric_limits<double>::max());
thread_local uniform_int_distribution<int>                  randomizer::which_rndm(0,1);
thread_local uniform_int_distribution<unsigned int>         randomizer::ctrl_rndm(0, 7);
thread_local uniform_int_distribution<unsigned int>         randomizer::rm_rndm(0, 4);
thread_local uniform_int_distribution<int>                  randomizer::int_rndm(INT32_MIN, INT32_MAX);
thread_local uniform_int_distribution<int>                  randomizer::sign_rndm(0,1);

// Initializes Public Variables
float                   randomizer::singleA;
float                   randomizer::singleB;
double                  randomizer::doubleA;
double                  randomizer::doubleB;
int                     randomizer::intA;
int                     randomizer::intB;
int                     randomizer::signA;
int                     randomizer::signB;
unsigned int            randomizer::ctrl;
unsigned int            randomizer::rm;
unsigned long           randomizer::op_a;
unsigned long           randomizer::op_b;
unsigned                randomizer::seed;


randomizer::randomizer(){

}

randomizer::randomizer(unsigned seed) {
    this->seed = seed;
}

void randomizer::GenSingle(float singleA_i, float singleB_i){

    singleA = singleA_i;
    singleB = singleB_i;

    op_a = ConvertToUL(singleA_i);
    op_b = ConvertToUL(singleB_i);
}

void randomizer::GenDouble(double doubleA_i, double doubleB_i){

    doubleA = doubleA_i;
    doubleB = doubleB_i;
    op_a    = ConvertToUL(doubleA_i);
    op_b    = ConvertToUL(doubleB_i);

}

void randomizer::GenInt(int intA_i, int intB_i){

    intA = intA_i;
    intB = intB_i;
    op_a = ConvertToUL(intA_i);
    op_b = ConvertToUL(intB_i);

}

void randomizer::GenInput(unsigned ctrl_i, unsigned rm_i,
                          int intA_i, int intB_i,
                          float singleA_i, float singleB_i,
                          double doubleA_i, double doubleB_i){

    do      ctrl = ctrl_rndm(gen32);
    while   (inRange<unsigned>(ctrl, 2, 3));

    rm = rm_i;

    if (inRange<unsigned int>(ctrl, 0, 1))
        GenInt(intA_i, intB_i);
    else if (inRange<unsigned int>(ctrl, 4, 5))
        GenSingle(singleA_i, singleB_i);
    else
        GenDouble(doubleA_i, doubleB_i);

}

int randomizer::RandInt(){
    return int_rndm(gen32);
}
int randomizer::RandSign(){
    bool sign_bool = sign_rndm(gen32);
    return sign_bool ? -1 : 1;
}
float randomizer::RandSingle(){
    return (which_rndm(gen32) ? RandSign()*s_rndm1(gen32) : RandSign()*s_rndm2(gen32));
}
double randomizer::RandDouble(){
    bool sign = RandSign();
    return (which_rndm(gen32) ? RandSign()*d_rndm1(gen32) : RandSign()*d_rndm2(gen32));
}
unsigned randomizer::RandCtrl(){
    return ctrl_rndm(gen32);
}
unsigned randomizer::RandRM(){
    return rm_rndm(gen32);
}