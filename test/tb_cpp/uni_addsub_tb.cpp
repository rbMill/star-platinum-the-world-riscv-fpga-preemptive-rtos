#include <verilated.h>
#include "Vuni_addsub.h"
#include "../test/base_cpp/cover.h"
#include "../test/base_cpp/convert.h"
#include "../test/tb_checker_cpp/uni_addsub_checker.h"
#include <cmath>
#include <typeinfo>

constexpr int TESTNUM = 1 << 4;

int main(int argc, char** argv) {
    // Initialize Verilator
    Verilated::commandArgs(argc, argv);

    // Instantiate the design
    Vuni_addsub* dut = new Vuni_addsub;

    // Instantiate the Coverage Class
    cover* cov = new cover(Verilated::randSeed());

    // Instantiate the Design-Specific Checker Class
    uni_addsub_checker* check = new uni_addsub_checker();

    // Instantiate the Converter Class
    convert* cnvrt = new convert();

    // Simulation loop
    for (int cycle = 0; cycle < (int)TESTNUM; cycle++) {

        cov->GenInput();
        dut->op_a   = cov->op_a;
        dut->op_b   = cov->op_b;
        dut->ctrl   = cov->ctrl;
        dut->rm     = cov->rm;
        dut->eval();
        cov->sample();

        // cout << ((string)typeid(dut->out).name() == "m") << endl;
        // cout << typeid(dut->op_a).name() << endl;
        // cout << typeid(cov->op_a).name() << endl;
        // cout << typeid(cov->ctrl).name() << endl;
        // cout << typeid(dut->ctrl).name() << endl;
        // printf("CYCLE: %d ", cycle);
        if (check->inRange<unsigned int>(cov->ctrl, 0 , 1)) {
            // printf("CTRL: %d, RM: %d, OpA: %ld, OpB: %ld, Out: %d X_Out: %d IsCorrect: %d\n", cov->ctrl,
            //         cov->rm, cov->op_a, cov->op_b, dut->out, (cov->ctrl ? (cov->intA - cov->intB) : (cov->intA + cov->intB)), 
            //         check->IsCorrect(dut->out));
        }
        else if (check->inRange<unsigned int>(cov->ctrl, 4, 5)){
            float result = (cov->ctrl == 4) ? (cov->singleA + cov->singleB) : (cov->singleA - cov->singleB);
            printf("CTRL: %d, RM: %d, OpA: %g, OpB: %g, Out: %g, X_Out: %g, IsCorrect: %d\n", cov->ctrl,
                    cov->rm, cov->singleA, cov->singleB, check->ConvertFromUL<float>(dut->out), 
                    result,
                    check->IsCorrect(dut->out));
            printf("  OpA Str: %s\n", check->ConvertTo64BitStr(dut->op_a).c_str());
            printf("  OpB Str: %s\n", check->ConvertTo64BitStr(dut->op_b).c_str());
            printf("  Out Str: %s\n", check->ConvertTo64BitStr(dut->out).c_str());
            printf("X_Out Str: %s\n", check->ConvertTo64BitStr(result).c_str());
        }
        else {
            double result = (cov->ctrl == 6) ? (cov->doubleA + cov->doubleB) : (cov->doubleA - cov->doubleB);
            printf("CTRL: %d, RM: %d, OpA: %g, OpB: %g, Out: %g, X_Out: %g, IsCorrect: %d\n", cov->ctrl,
                cov->rm, cov->doubleA, cov->doubleB, check->ConvertFromUL<double>(dut->out), 
                result,
                check->IsCorrect(dut->out));
            printf("  OpA Str: %s\n", check->ConvertTo64BitStr(dut->op_a).c_str());
            printf("  OpB Str: %s\n", check->ConvertTo64BitStr(dut->op_b).c_str());
            printf("  Out Str: %s\n", check->ConvertTo64BitStr(dut->out).c_str());
            printf("X_Out Str: %s\n", check->ConvertTo64BitStr(result).c_str());
        }

    }

    cov->isNotCovered(1);
    cov->print_cover("uni_addsub_cov.txt");
    cout << "Seed Number: " << Verilated::randSeed() << endl;

    // Cleanup
    delete dut;
    delete cov;
    delete check;
    return 0;
}