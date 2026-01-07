#ifndef CONVERT_H
#define CONVERT_H

#include <typeinfo>
#include <climits>
#include <iostream>
#include <bitset>
#include <string>
#include <cstring>
#include <cstdint>

using namespace std;

class convert
{
public:
    convert();

    /* 
    
        CONVERSION FUNCTIONS

    */

    // Converts Unsigned Long to Int, Float, Double
    // Syntax: class_instance->ConvertFromUL<*data_type*>(*data_to_convert*);
    template <typename T>
    static T ConvertFromUL(unsigned long num){
        if ((string)typeid(T).name() == "i"){
            if (num <= INT_MAX) return static_cast<int>(num);
            else {
                cerr << "ERROR: Unsigned Long Argument > INT32_MAX" << endl;
                return 0;
            }
        }
        else if ((string)typeid(T).name() == "f"){
            string bitstr = ConvertTo64BitStr(num);
            bitstr = bitstr[0] + bitstr.substr(4, 8) + bitstr.substr(12, 23);
            bitset<32>bitset_str(bitstr);
            unsigned long bitset_ul = bitset_str.to_ulong();
            float f_val;
            memcpy(&f_val, &bitset_ul, sizeof(f_val));
            return f_val;
        }
        else if ((string)typeid(T).name() == "d"){
            double d_val;
            memcpy(&d_val, &num, sizeof(d_val));
            return d_val;
        }
        else {
            cerr << "HAS NO IMPLEMENTED CONVERSION FOR THIS DATA TYPE" << endl;
            return 0;
        }
    }

    // Converts Int, Float, Double to Unsigned Long
    // Syntax: class_instance->ConvertToUL(*data_to_convert*);
    template <typename T>
    static unsigned long ConvertToUL(T num){
        if ((string)typeid(num).name() == "i"){
            string bitstr = ConvertTo64BitStr(num);
            return stoul(bitstr, nullptr, 2);
        }
        else if ((string)typeid(num).name() == "f"){
            string bitstr = ConvertTo64BitStr(num);
            return stoul(bitstr, nullptr, 2);
        }
        else if ((string)typeid(num).name() == "d"){
            string bitstr = ConvertTo64BitStr(num);
            return stoul(bitstr, nullptr, 2);
        }
        else {
            cerr << "HAS NO IMPLEMENTED CONVERSION FOR THIS DATA TYPE" << endl;
            return 0;
        }
    }

    // Converts Int, Float, Double to 64-Bit Binary String
    // Syntax: class_instance->ConvertTo64BitStr(*data_to_convert*);
    template <typename T>
    static string ConvertTo64BitStr(T num, bool div = false, bool isDouble = false){
        if ((string)typeid(num).name() == "i"){
            bitset<32>bitset_int(num);
            string bitstr = bitset_int.to_string();
            return string(32 , '0') + bitstr;
        }
        else if ((string)typeid(num).name() == "f"){
            union {
                float single_float;
                uint32_t single_int;
            } single_u;
            single_u.single_float = num;
            string bitstr   = bitset<32>(single_u.single_int).to_string();
            string bitstr64 = bitstr[0] + string(3, '0') + bitstr.substr(1, 8) + bitstr.substr(9, 23) + string(29, '0');
            return WithDivider(bitstr64, div, false); 
        }
        else if ((string)typeid(num).name() == "d"){
            union {
                double double_double;
                uint64_t double_int;
            } double_u;
            double_u.double_double = num;
            string bitstr = bitset<64>(double_u.double_int).to_string();
            return WithDivider(bitstr, div, true); 
        }
        else if ((string)typeid(num).name() == "m"){
            string bitstr = bitset<64>(num).to_string();
            return WithDivider(bitstr, div, isDouble); 
        }
        else {
            cerr << "HAS NO IMPLEMENTED CONVERSION FOR THIS DATA TYPE" << endl;
            return "0";
        }
    }

private:
    static string WithDivider(string bitstr, bool div = false, bool isDouble = false);
};

#endif