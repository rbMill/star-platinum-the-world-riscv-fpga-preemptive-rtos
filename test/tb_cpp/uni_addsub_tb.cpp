#include <verilated.h>
#include "Vuni_addsub.h"
#include "../test/base_cpp/cover.h"
#include "../test/tb_checker_cpp/uni_addsub_checker.h"
#include <cmath>

// #define TESTNUM pow(2, 5)

constexpr int TESTNUM = 1 << 7;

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

        printf("CYCLE: %d ", cycle);
        if (check->inRange<unsigned int>(cov->ctrl, 0 , 1)) {
            printf("CTRL: %d, RM: %d, OpA: %ld, OpB: %ld, Out: %ld IsCorrect: %d\n", cov->ctrl,
                    cov->rm, cov->op_a, cov->op_b, dut->out, check->IsCorrect(dut->out));
        }
        else {
            printf("CTRL: %d, RM: %d, OpA: %g, OpB: %g, Out: %g IsCorrect: %d\n", cov->ctrl,
                    cov->rm, (double)cov->op_a, (double)cov->op_b, (double)dut->out, check->IsCorrect(dut->out));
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