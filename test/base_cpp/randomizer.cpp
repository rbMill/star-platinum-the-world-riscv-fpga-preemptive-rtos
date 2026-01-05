#include "randomizer.h"

// Initializes Randomizer Engine
thread_local mt19937                                        randomizer::gen32{seed};
thread_local mt19937_64                                     randomizer::gen64{seed};

// Initializes uniform_int_distribution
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
string                  randomizer::singleA_bitstr;
string                  randomizer::singleB_bitstr;
double                  randomizer::doubleA;
double                  randomizer::doubleB;
int                     randomizer::intA;
int                     randomizer::intB;
int                     randomizer::signA;
int                     randomizer::signB;

unsigned int            randomizer::ctrl;
unsigned int            randomizer::rm;

unsigned long long      randomizer::op_a;
unsigned long long      randomizer::op_b;
string                  randomizer::op_a_bitstr;
string                  randomizer::op_b_bitstr;

unsigned                randomizer::seed;


randomizer::randomizer(){

}

randomizer::randomizer(unsigned seed) {
    this->seed = seed;
}

void randomizer::GenSingle(float singleA_i, float singleB_i){

    singleA = singleA_i;
    singleB = singleB_i;

    // Convert Float to Binary String
    singleA_bitstr = ConvertFloatToBitStr(singleA_i);
    singleB_bitstr = ConvertFloatToBitStr(singleB_i);

    // Formats the 32-bit Single Precision Binary Form to 64-bit
    op_a_bitstr = singleA_bitstr[0] + string(3, '0') +  singleA_bitstr.substr(1, 31) + string(29, '0'); 
    op_b_bitstr = singleB_bitstr[0] + string(3, '0') +  singleB_bitstr.substr(1, 31) + string(29, '0'); 

}

string randomizer::ConvertFloatToBitStr(float float_i){
    uint32_t int_rep;
    memcpy(&int_rep, &float_i, sizeof(float_i));
    bitset<32>bits(int_rep);
    return bits.to_string();
}

void randomizer::GenDouble(double doubleA_i, double doubleB_i){

    doubleA = doubleA_i;
    doubleB = doubleB_i;

    // Convert Double to Binary String
    op_a_bitstr = ConvertDoubleToBitStr(doubleA_i);
    op_b_bitstr = ConvertDoubleToBitStr(doubleB_i);
}

string randomizer::ConvertDoubleToBitStr(double double_i){
    uint64_t int_rep;
    memcpy(&int_rep, &double_i, sizeof(double_i));
    bitset<64>bits(int_rep);
    return bits.to_string();
}

void randomizer::GenInt(int intA_i, int intB_i){

    intA = intA_i;
    intB = intB_i;

    // Convert Int to 64-Bit Binary String
    op_a_bitstr = string(32, '0') + bitset<32>(intA).to_string();
    op_b_bitstr = string(32, '0') + bitset<32>(intB).to_string();
}

void randomizer::GenInput(unsigned ctrl_i, unsigned rm_i,
                          int intA_i, int intB_i,
                          bool signA_i, bool signB_i,
                          float singleA_i, float singleB_i,
                          double doubleA_i, double doubleB_i){

    do      ctrl = ctrl_rndm(gen32);
    while   (inRange<unsigned>(ctrl, 2, 3));

    signA = signA_i ? -1 : 1;
    signB = signB_i ? -1 : 1;

    rm = rm_i;

    if (inRange<int>(ctrl, 0, 1))
        GenInt(intA_i, intB_i);
    else if (inRange<int>(ctrl, 4, 5))
        GenSingle(singleA_i, singleB_i);
    else
        GenDouble(doubleA_i, doubleB_i);

    bitset<64>bitstrA(op_a_bitstr);
    bitset<64>bitstrB(op_b_bitstr);

    op_a = bitstrA.to_ullong();
    op_b = bitstrB.to_ullong();

}

int randomizer::HexToInt(string hex_str){
    return stoul(hex_str, nullptr, 16);
}

long long randomizer::HexToLongLong(string hex_str){
    return stoull(hex_str, nullptr, 16);
}

float randomizer::HexToFloat(string hex_str){
    uint32_t int_bits = stoul(hex_str, nullptr, 16);
    float f_val;
    memcpy(&f_val, &int_bits, sizeof(f_val));
    return f_val;
}

double randomizer::HexToDouble(string hex_str){
    uint64_t int_bits = stoull(hex_str, nullptr, 16);
    double d_val;
    memcpy(&d_val, &int_bits, sizeof(d_val));
    return d_val;
}