#include "convert.h"

convert::convert(){
}

string convert::WithDivider(string bitstr, bool div, bool isDouble){
    if (div) {
        if (isDouble)
            return bitstr[0] + string(1, '_') + bitstr.substr(1, 11) + string(1, '_') + bitstr.substr(12, 52);
        else
            return bitstr[0] + string(1, '_') + bitstr.substr(1, 11) + string(1, '_') + bitstr.substr(12, 23) + string(1, '_') + bitstr.substr(35, 29);
    }
    return bitstr;
}