#!/bin/bash

# Configuration
NUM_RUNS=$1  # Number of simulations to run
TEST=$2
TESTBENCH_EXEC=obj_dir/$TEST # Path to your compiled executable
LOG_DIR=sim_logs/$TEST     # Directory to store logs

# Create log directory if it doesn't exist
mkdir -p "$LOG_DIR"

echo "Starting $NUM_RUNS simulations with unique seeds..."

for i in $(seq 1 $NUM_RUNS); do
    # Generate a unique seed based on the current time and iteration
    SEED=$(($(date +%s) + $i))

    echo "--- Running simulation $i ---"
    LOG_FILE="$LOG_DIR/${TEST}_run_${i}.log"

    # Run the simulation with the specific seed and redirect output to a log file
    # The +verilator+seed+ option passes the seed to the simulator runtime
    $TESTBENCH_EXEC +verilator+seed+$SEED > "$LOG_FILE" 2>&1

    # Check the exit status of the simulation
    if [ $? -eq 0 ]; then
        echo "PASSED : Simulation $i. Log: $LOG_FILE"
        echo "SEED: $SEED" | tee -a "$LOG_FILE"
    else
        echo "FAILED : Simulation $i. Log: $LOG_FILE"
        echo "SEED: $SEED" | tee -a "$LOG_FILE"
        break
    fi

done

echo "All simulations finished."
