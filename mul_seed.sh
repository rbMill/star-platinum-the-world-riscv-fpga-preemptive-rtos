#!/bin/bash

set -u

############################################
# Configuration
############################################
NUM_RUNS=$1                 # Number of simulations
TEST=$2
TESTBENCH_EXEC="obj_dir/$TEST"
LOG_DIR="sim_logs/$TEST"
SIM_TIMEOUT=$3             # seconds per simulation

############################################
# Validation
############################################
if [[ -z "${NUM_RUNS:-}" || -z "${TEST:-}" ]]; then
    echo "Usage: $0 <num_runs> <test_executable>"
    exit 1
fi

if [[ ! -x "$TESTBENCH_EXEC" ]]; then
    echo "ERROR: Executable $TESTBENCH_EXEC not found or not executable"
    exit 1
fi

mkdir -p "$LOG_DIR"

echo "=================================="
echo "Executable   : $TESTBENCH_EXEC"
echo "Simulations  : $NUM_RUNS"
echo "Timeout (s)  : $SIM_TIMEOUT"
echo "Log directory: $LOG_DIR"
echo "=================================="

############################################
# Run simulations
############################################
for i in $(seq 1 "$NUM_RUNS"); do
    SEED=$(($(date +%s) + i))
    LOG_FILE="$LOG_DIR/${TEST}_run_${i}.log"

    echo "--- Running simulation $i (seed=$SEED) ---"

    {
        echo "=================================="
        echo "Simulation ID : $i"
        echo "Executable    : $TESTBENCH_EXEC"
        echo "Seed          : $SEED"
        echo "Timeout (s)   : $SIM_TIMEOUT"
        echo "Start time    : $(date)"
        echo "=================================="
        echo

        timeout "$SIM_TIMEOUT" stdbuf -oL -eL \
            "$TESTBENCH_EXEC" +verilator+seed+"$SEED"
        status=$?

        echo
        echo "=================================="
        echo "Exit status   : $status"
        if [[ $status -eq 124 ]]; then
            echo "Reason        : TIMEOUT"
        fi
        echo "End time      : $(date)"
        echo "=================================="

        if [[ $status -eq 0 ]]; then
            echo "Simulation result: PASSED"
        else
            echo "Simulation result: FAILED"
        fi
        echo "=================================="
    } >"$LOG_FILE" 2>&1

    if [[ $status -eq 0 ]]; then
        echo "PASSED : Simulation $i → $LOG_FILE"
    else
        echo "FAILED : Simulation $i → $LOG_FILE"
    fi
done

echo "=================================="
echo "All simulations finished"
echo "Logs available in: $LOG_DIR"
echo "=================================="