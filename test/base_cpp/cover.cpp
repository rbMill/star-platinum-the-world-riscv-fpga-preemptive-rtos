#include "cover.h"

cover::cover(unsigned seed){
    this->seed = seed;
    int_mode    = mode_t::ADD;
    int_category= int_category_e::int_NORMAL;
    fp_category = fp_category_e::fp_NORMAL;
    fp_mode     = mode_t::ADD;
}

void cover::sample(){
    CheckCovPointCond();
    
    if (inRange<unsigned>(ctrl, 0, 1)){
        int_mode = (mode_t)ctrl;
        cov_int[int_mode][int_category][POSxPOS] += ((intA >= 0) && (intB >= 0));
        cov_int[int_mode][int_category][POSxNEG] += ((intA >= 0) && (intB  < 0));
        cov_int[int_mode][int_category][NEGxPOS] += ((intA  < 0) && (intB >= 0));
        cov_int[int_mode][int_category][NEGxNEG] += ((intA  < 0) && (intB  < 0));
    }
    else if (inRange<unsigned>(ctrl, 4, 7)){
        fp_mode = ((ctrl == 4) || (ctrl == 6)) ? mode_t::ADD : mode_t::SUB;
        cov_fp[fp_isDouble][fp_mode][rm][fp_category][POSxPOS] +=   ( fp_isDouble && ( signbit(doubleA) &&  signbit(doubleB))) ||
                                                                    (!fp_isDouble && ( signbit(singleA) &&  signbit(singleB)));
        cov_fp[fp_isDouble][fp_mode][rm][fp_category][POSxNEG] +=   ( fp_isDouble && ( signbit(doubleA) && !signbit(doubleB))) ||
                                                                    (!fp_isDouble && ( signbit(singleA) && !signbit(singleB)));
        cov_fp[fp_isDouble][fp_mode][rm][fp_category][NEGxPOS] +=   ( fp_isDouble && (!signbit(doubleA) &&  signbit(doubleB))) ||
                                                                    (!fp_isDouble && (!signbit(singleA) &&  signbit(singleB)));
        cov_fp[fp_isDouble][fp_mode][rm][fp_category][NEGxNEG] +=   ( fp_isDouble && (!signbit(doubleA) && !signbit(doubleB))) ||
                                                                    (!fp_isDouble && (!signbit(singleA) && !signbit(singleB)));
        
        // Include the exceptions
    }
}

void cover::CheckCovPointCond(){
    if (inRange<unsigned>(ctrl, 0, 1)) {
        int_posnormA    = inRange<int>(intA,  1, INT32_MAX-1);
        int_negnormA    = inRange<int>(intA, -1, INT32_MIN+1); 
        int_zeroA       = intA == 0;
        int_mostposA    = intA == INT32_MAX;
        int_mostnegA    = intA == INT32_MIN;

        int_posnormB    = inRange<int>(intB,  1, INT32_MAX-1);
        int_negnormB    = inRange<int>(intB, -1, INT32_MIN+1); 
        int_zeroB       = intB == 0;
        int_mostposB    = intB == INT32_MAX;;
        int_mostnegB    = intB == INT32_MIN;;
    }
    else if (inRange<unsigned>(ctrl, 4, 5)){
        fp_isDouble     = false;
        
        fp_posnormA     = inRange<float>(singleA,  numeric_limits<float>::denorm_min(), numeric_limits<float>::max());
        fp_negnormA     = inRange<float>(singleA, -numeric_limits<float>::denorm_min(), numeric_limits<float>::lowest());
        fp_poszeroA     = singleA == +0.0;        
        fp_negzeroA     = singleA == -0.0;
        fp_mostposA     = singleA == numeric_limits<float>::max();
        fp_mostnegA     = singleA == numeric_limits<float>::lowest();
        
        fp_posnormB     = inRange<float>(singleB,  numeric_limits<float>::denorm_min(), numeric_limits<float>::max());
        fp_negnormB     = inRange<float>(singleB, -numeric_limits<float>::denorm_min(), numeric_limits<float>::lowest());
        fp_poszeroB     = singleB == +0.0;        
        fp_negzeroB     = singleB == -0.0;
        fp_mostposB     = singleB == numeric_limits<float>::max();
        fp_mostnegB     = singleB == numeric_limits<float>::lowest();
        
    }
    else if (inRange<unsigned>(ctrl, 6, 7)){
        fp_isDouble     = true;

        fp_posnormA     = inRange<double>(doubleA,  numeric_limits<double>::denorm_min(), numeric_limits<double>::max());
        fp_negnormA     = inRange<double>(doubleA, -numeric_limits<double>::denorm_min(), numeric_limits<double>::lowest());
        fp_poszeroA     = doubleA == +0.0;        
        fp_negzeroA     = doubleA == -0.0;
        fp_mostposA     = doubleA == numeric_limits<double>::max();
        fp_mostnegA     = doubleA == numeric_limits<double>::lowest();
        
        fp_posnormB     = inRange<double>(doubleB,  numeric_limits<double>::denorm_min(), numeric_limits<double>::max());
        fp_negnormB     = inRange<double>(doubleB, -numeric_limits<double>::denorm_min(), numeric_limits<double>::lowest());
        fp_poszeroB     = doubleB == +0.0;        
        fp_negzeroB     = doubleB == -0.0;
        fp_mostposB     = doubleB == numeric_limits<double>::max();
        fp_mostnegB     = doubleB == numeric_limits<double>::lowest();

    }

    // Categorizes the Inputs
    Categorize();

}

bool cover::isNotCovered(int min_cover = 1){
    for (const auto& mode : cov_int){
        for (const auto& category : mode){
            for (const auto& signs : category){
                int_zerocov_count += (signs < min_cover);
                int_totalcov_count++;
            }
        }
    }

    bool count = false;
    for (const auto& isDouble : cov_fp){
        for (const auto& mode : isDouble){
            for (const auto& rm : mode){
                for (const auto& category : rm){
                    for (const auto& signs : category){
                        if (!count) s_zerocov_count += (signs < min_cover);
                        else        d_zerocov_count += (signs < min_cover);
                        fp_totalcov_count++;
                    }        
                }        
            }        
        }
        count = !count;
    }

    return (int_zerocov_count + s_zerocov_count + d_zerocov_count) != 0;
}

void cover::print_cover(string filename){
    string mode_str;
    string cat_str;
    string rm_str;
    string isDouble_str;

    string dir = "./coverage_report/" + filename;

    FILE* file = fopen(dir.c_str(), "w");

    fprintf(file, "SUMMARY OF FUNCTIONAL COVERAGE\n");

    fprintf(file, " Integer   --> Result: %4.2f%% (%0d out of %0d)\n", ((float)(int_totalcov_count-int_zerocov_count)/int_totalcov_count)*100,
                                                        int_totalcov_count-int_zerocov_count, int_totalcov_count);
    fprintf(file, " FP_Single --> Result: %4.2f%% (%0d out of %0d)\n", ((float)((fp_totalcov_count/2)-s_zerocov_count)/(fp_totalcov_count/2))*100,
                                                        (fp_totalcov_count/2)-s_zerocov_count, (fp_totalcov_count/2));
    fprintf(file, " FP_Double --> Result: %4.2f%% (%0d out of %0d)\n", ((float)((fp_totalcov_count/2)-d_zerocov_count)/(fp_totalcov_count/2))*100,
                                                        (fp_totalcov_count/2)-d_zerocov_count, (fp_totalcov_count/2));

    // Print Coverage Result for Integer
    fprintf(file, "\nFUNCTIONAL COVERAGE FOR INTEGER\n");
    for (int mode = mode_t::ADD ; mode <= mode_t::SUB ; mode++){
        mode_str = mode_str[mode];
        fprintf(file, "Operation: %s\n", mode_str.c_str());

        for (int category = int_category_e::int_NORMAL; category <= int_category_e::int_MOST_NEGATIVE_x_NORMAL; category++){
            cat_str = int_category_str[category];
            fprintf(file, "  Category: %-23s\n", cat_str.c_str());

            for (int signs = signs_t::POSxPOS; signs <= signs_t::NEGxNEG; signs++){
                fprintf(file, "    Sign: %s Count: %d\n", signs_str[signs].c_str(), cov_int[mode][category][signs]);
            }
        }
    }

    // Print Coverage Result for Floating Point
    fprintf(file, "\nFUNCTIONAL COVERAGE FOR FLOATING POINT\n");
    for (int isDouble = 0; isDouble < 2 ; isDouble++){
        isDouble_str = isDouble ? "Double" : "Single";

        fprintf(file, "Type: %s\n", isDouble_str.c_str());

        for (int mode = mode_t::ADD ; mode <= mode_t::SUB ; mode++){
            mode_str = mode_str[mode];
        
            for (int rm = 0; rm < 5; rm++)
            {
                rm_str = fp_rm_str[rm];
                fprintf(file, "  Rounding Mode: %s\n", rm_str.c_str());

                for (int category = fp_category_e::fp_NORMAL; category <= fp_category_e::fp_EXCEPTIONS; category++){
                    cat_str = fp_category_str[category];
                    fprintf(file, "    Category: %s\n", cat_str.c_str());

                    for (int signs = signs_t::POSxPOS; signs <= signs_t::NEGxNEG; signs++){
                        fprintf(file, "      Sign: %s Count: %d\n", signs_str[signs].c_str(), cov_fp[isDouble][mode][rm][category][signs]);
                    }

                }
            }
        }
    }

    fclose(file);

}

void cover::Categorize(){
    // Int Category
    if ((int_posnormA || int_negnormA) && (int_posnormB || int_negnormB)){
            int_category = int_category_e::int_NORMAL;
        }
    else if ((int_zeroA && int_posnormB) || (int_zeroA && int_negnormB) ||
             (int_posnormA && int_zeroB) || (int_negnormA && int_zeroB)){
            int_category = int_category_e::int_ZERO_x_NORMAL;
        }
    else if ((int_mostposA && int_mostposB) || (int_mostposA && int_mostnegB) ||
             (int_mostnegA && int_mostposB) || (int_mostnegA && int_mostnegB)){
            int_category = int_category_e::int_CORNER_CASES;
        }
    else if ((int_zeroA && int_mostposB) || (int_zeroA && int_mostnegB) ||
             (int_mostposA && int_zeroB) || (int_mostnegA && int_zeroB)){
            int_category = int_category_e::int_ZERO_x_CORNER_CASES;
        }
    else if ((int_mostposA && int_posnormB) || (int_mostposA && int_negnormB) ||
             (int_posnormA && int_mostposB) || (int_negnormA && int_mostposB)){
            int_category = int_category_e::int_MOST_POSITIVE_x_NORMAL;
        }
    else if ((int_mostnegA && int_posnormB) || (int_mostnegA && int_negnormB) ||
             (int_posnormA && int_mostnegB) || (int_negnormA && int_mostnegB)){
            int_category = int_category_e::int_MOST_POSITIVE_x_NORMAL;
        }
        
    // FP Category
    if ((fp_posnormA || fp_negnormA) && (fp_posnormB || fp_negnormB)  ){
            fp_category = fp_category_e::fp_NORMAL;
        }
    else if ((fp_posnormA || fp_negnormA) && (fp_poszeroB || fp_negzeroB)){
            fp_category = fp_category_e::fp_NORMAL_x_ZERO;
        }
    else if ((fp_poszeroA || fp_negzeroA) && (fp_posnormB || fp_negnormB)){
            fp_category = fp_category_e::fp_ZERO_x_NORMAL;
        }
    else if ((fp_mostposA || fp_mostnegA) && (fp_mostposB || fp_mostnegB)){
            fp_category = fp_category_e::fp_CORNER_CASES;
        }
    else if ((fp_mostposA || fp_mostnegA) && (fp_posnormB || fp_negnormB)){
            fp_category = fp_category_e::fp_CORNER_CASES_x_NORMAL;
        }
    else if ((fp_posnormA || fp_negnormA) && (fp_mostposB || fp_mostnegB)){
            fp_category = fp_category_e::fp_NORMAL_x_CORNER_CASES;
        }
    else if ((fp_mostposA || fp_mostnegA) && (fp_poszeroB || fp_negzeroB)){
            fp_category = fp_category_e::fp_CORNER_CASES_x_ZERO;
        }
    else if ((fp_poszeroA || fp_negzeroA) && (fp_mostposB || fp_mostnegB)){
            fp_category = fp_category_e::fp_ZERO_x_CORNER_CASES;
        }
    else if ((fp_poszeroA || fp_negzeroA) && (fp_poszeroB || fp_negzeroB)){
            fp_category = fp_category_e::fp_ZEROES;
        }

}