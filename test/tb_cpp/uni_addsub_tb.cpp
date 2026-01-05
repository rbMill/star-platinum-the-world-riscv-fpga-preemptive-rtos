// testbench.cpp
#include <verilated.h>
#include "Vuni_addsub.h"
#include "../test/base_cpp/cover.h"
#include "../test/base_cpp/uni_addsub_checker.h"
#include <cmath>

#define TESTNUM pow(2, 5)

int main(int argc, char** argv) {
    // Initialize Verilator
    Verilated::commandArgs(argc, argv);

    // Instantiate the design
    Vuni_addsub* dut = new Vuni_addsub;

    // Instantiate the Coverage Class
    cover* cov = new cover(Verilated::randSeed());

    // Instantiate the Design-Specific Checker Class
    uni_addsub_checker* check = new uni_addsub_checker();

    // Simulation loop
    for (int cycle = 0; cycle < (int)TESTNUM; cycle++) {

        cov->GenInput();
        dut->op_a   = cov->op_a;
        dut->op_b   = cov->op_b;
        dut->ctrl   = cov->ctrl;
        dut->rm     = cov->rm;
        dut->eval();
        cov->sample();
        cout << check->IsCorrect; << endl;

        
        // printf("CYCLE: %d CTRL: %d, Out: %ld\n", cycle, dut->ctrl, dut->out);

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