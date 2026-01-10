#!/bin/bash

# Default values
VTOP_NAME="Vtop"
NUM_SIMS=10
MAX_THREADS=4
BASE_LOG_DIR="sim_logs"

usage() {
    echo "Usage: $0 [-v vtop_name] [-n num_sims] [-t threads]"
    echo "  -v: Name of the binary inside ./obj_dir/ (default: Vtop)"
    echo "  -n: Total number of simulations (default: 10)"
    echo "  -t: Max concurrent threads (default: 4)"
    exit 1
}

while getopts "v:n:t:h" opt; do
    case $opt in
        v) VTOP_NAME=$OPTARG ;;
        n) NUM_SIMS=$OPTARG ;;
        t) MAX_THREADS=$OPTARG ;;
        h) usage ;;
        *) usage ;;
    esac
done

# Path logic
VTOP_PATH="./obj_dir/$VTOP_NAME"
TARGET_LOG_DIR="${BASE_LOG_DIR}/${VTOP_NAME}"

# Verification
if [ ! -f "$VTOP_PATH" ]; then 
    echo "Error: Binary '$VTOP_PATH' not found!"
    exit 1
fi

# Create directory structure: sim_logs/Vtop_name/
mkdir -p "$TARGET_LOG_DIR"

# Tracking Arrays
declare -A RUNNING_JOBS
declare -A JOB_DETAILS

echo "-------------------------------------------------------"
echo "Target Binary: $VTOP_PATH"
echo "Configuration: $NUM_SIMS sims | $MAX_THREADS threads"
echo "Log Location:  ./$TARGET_LOG_DIR/"
echo "-------------------------------------------------------"

# Function to run a single simulation
run_single_sim() {
    local id=$1
    local seed=$SRANDOM
    local log_file="./${TARGET_LOG_DIR}/sim_${id}_seed.log"
    
    echo "=== Sim ID: $id | Seed: $seed ===" > "$log_file"
    echo "Command: $VTOP_PATH +seed=$seed" >> "$log_file"
    echo "Timestamp: $(date)" >> "$log_file"
    echo "---------------------------------" >> "$log_file"
    
    # Run and capture output
    if ! "$VTOP_PATH" +seed="$seed" >> "$log_file" 2>&1; then
        return 1
    fi
    return 0
}

current_sim=1
completed_sims=0

# Save cursor position
echo -ne "\033[s" 

while [ $completed_sims -lt $NUM_SIMS ]; do
    # 1. Launch new jobs
    while [ ${#RUNNING_JOBS[@]} -lt $MAX_THREADS ] && [ $current_sim -le $NUM_SIMS ]; do
        run_single_sim "$current_sim" &
        pid=$!
        RUNNING_JOBS[$pid]=$current_sim
        JOB_DETAILS[$pid]="Sim #$current_sim"
        ((current_sim++))
    done

    # 2. Refresh Display
    echo -ne "\033[u" # Restore cursor
    echo -e "\n--- CURRENTLY EXECUTING ---"
    for pid in "${!RUNNING_JOBS[@]}"; do
        if ps -p $pid > /dev/null; then
            echo -e "  [RUNNING] PID $pid: ${JOB_DETAILS[$pid]}          "
        else
            # Small fallback for race conditions where process just finished
            echo -e "  [FINISHING] PID $pid: ${JOB_DETAILS[$pid]}        "
        fi
    done
    echo -e "---------------------------"
    echo -e "Progress: $completed_sims / $NUM_SIMS finished"

    # 3. Check for finished jobs
    for pid in "${!RUNNING_JOBS[@]}"; do
        if ! ps -p $pid > /dev/null; then
            wait $pid
            exit_code=$?
            sim_info=${JOB_DETAILS[$pid]}
            
            if [ $exit_code -ne 0 ]; then
                # Print error permanently above the status block
                echo -e "\033[1;31m[!] ERROR: $sim_info (PID: $pid) failed!\033[0m"
            fi
            
            unset RUNNING_JOBS[$pid]
            unset JOB_DETAILS[$pid]
            ((completed_sims++))
        fi
    done

    sleep 0.2
done

echo -e "\n\nSuccess: All simulations finished."
echo "Logs available in: ./$TARGET_LOG_DIR/"