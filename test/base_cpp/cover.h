#ifndef COVER_H
#define COVER_H

#include "randomizer.h"
#include <cmath>

class cover : public randomizer
{
public:
    cover(unsigned seed);

    int cov_int[2][6][4] = {};
    int cov_fp[2][2][5][10][4] = {};

    void sample();
    void CheckCovPointCond();
    bool isNotCovered(int min_cover);
    void Categorize();
    void print_cover(string filename);

private:

    int int_zerocov_count = 0;
    int int_totalcov_count = 0;
    int s_zerocov_count = 0;
    int d_zerocov_count = 0;
    int fp_totalcov_count = 0;

    string mode_str[2] = {"ADD", "SUB"};
    enum mode_t{
        ADD,
        SUB
    };

    string signs_str[4] = {
        "POSxPOS",
        "POSxNEG",
        "NEGxPOS",
        "NEGxNEG"
    };
    enum signs_t{
        POSxPOS,
        POSxNEG,
        NEGxPOS,
        NEGxNEG
    };

    // Integer Category Variable
    string int_category_str[6] = {
        "NORMAL",
        "ZERO_x_NORMAL",
        "CORNER_CASES",
        "ZERO_x_CORNER_CASES",
        "MOST_POSITIVE_x_NORMAL",
        "MOST_NEGATIVE_x_NORMAL"
    };
    enum int_category_e{
        int_NORMAL,
        int_ZERO_x_NORMAL,
        int_CORNER_CASES,
        int_ZERO_x_CORNER_CASES,
        int_MOST_POSITIVE_x_NORMAL,
        int_MOST_NEGATIVE_x_NORMAL
    };
    enum int_category_e int_category;
    enum mode_t int_mode;

    // Integer Conditions
    bool int_posnormA = false;
    bool int_negnormA = false;
    bool int_zeroA    = false;
    bool int_mostposA = false;
    bool int_mostnegA = false;
    bool int_posnormB = false;
    bool int_negnormB = false;
    bool int_zeroB    = false;
    bool int_mostposB = false;
    bool int_mostnegB = false;
    

    string fp_rm_str[5] = {
        "RNE",
        "RTZ",
        "RDN",
        "RUP",
        "RMM"
    };

    // Floating Point Category Variable
    string fp_category_str[10] = {
        "NORMAL",
        "NORMAL_x_ZERO",
        "ZERO_x_NORMAL",
        "CORNER_CASES",
        "CORNER_CASES_x_NORMAL",
        "NORMAL_x_CORNER_CASES",
        "CORNER_CASES_x_ZERO",
        "ZERO_x_CORNER_CASES",
        "ZEROES",
        "EXCEPTIONS"
    };
    enum fp_category_e{
        fp_NORMAL,
        fp_NORMAL_x_ZERO,
        fp_ZERO_x_NORMAL,
        fp_CORNER_CASES,
        fp_CORNER_CASES_x_NORMAL,
        fp_NORMAL_x_CORNER_CASES,
        fp_CORNER_CASES_x_ZERO,
        fp_ZERO_x_CORNER_CASES,
        fp_ZEROES,
        fp_EXCEPTIONS
    };
    enum fp_category_e fp_category;
    enum mode_t fp_mode;

    // FP Input Conditions
    bool fp_isDouble = false;
    bool fp_posnormA = false;
    bool fp_negnormA = false;
    bool fp_poszeroA = false;
    bool fp_negzeroA = false;
    bool fp_mostposA = false;
    bool fp_mostnegA = false;
    bool fp_posnormB = false;
    bool fp_negnormB = false;
    bool fp_poszeroB = false;
    bool fp_negzeroB = false;
    bool fp_mostposB = false;
    bool fp_mostnegB = false;
    
    // FP Output Conditions
    // bool fp_noexcept = false;
    // bool fp_overflow = false;
    // bool fp_underflow= false;
    // bool fp_inexact  = false;

};


#endif