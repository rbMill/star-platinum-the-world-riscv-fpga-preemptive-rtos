#!/usr/bin/env bash

set -u  # error on undefined vars

############################################
# Defaults
############################################
VTOP_NAME=""
NUM_SIMS=1
NUM_THREADS=1
OBJ_DIR="./obj_dir"

############################################
# Argument parsing
############################################
while [[ $# -gt 0 ]]; do
    case "$1" in
        --vtop)
            VTOP_NAME="$2"
            shift 2
            ;;
        --sims)
            NUM_SIMS="$2"
            shift 2
            ;;
        --threads)
            NUM_THREADS="$2"
            shift 2
            ;;
        *)
            echo "Unknown argument: $1"
            echo "Usage: $0 --vtop Vtop --sims N --threads T"
            exit 1
            ;;
    esac
done

############################################
# Validation
############################################
if [[ -z "$VTOP_NAME" ]]; then
    echo "ERROR: --vtop is required (example: --vtop Vtop)"
    exit 1
fi

VTOP="$OBJ_DIR/$VTOP_NAME"

if [[ ! -x "$VTOP" ]]; then
    echo "ERROR: Executable $VTOP does not exist or is not executable"
    exit 1
fi

############################################
# Log directory hierarchy
############################################
TOP_LOG_DIR="sim_logs"
LOG_DIR="$TOP_LOG_DIR/$VTOP_NAME"

mkdir -p "$LOG_DIR"

echo "=================================="
echo "Executable   : $VTOP"
echo "Simulations  : $NUM_SIMS"
echo "Threads      : $NUM_THREADS"
echo "Log directory: $LOG_DIR"
echo "=================================="

############################################
# Job tracking
############################################
declare -A JOB_PIDS
RUNNING=0

############################################
# Simulation runner
############################################
run_sim() {
    local sim_id="$1"

    # Generate a 31-bit seed (< 2147483648)
    local seed=$(( (RANDOM << 16 | RANDOM) % 2147483648 ))

    local log_file="$LOG_DIR/sim_${sim_id}.log"
    local err_file="$LOG_DIR/sim_${sim_id}.err"

    # Run the simulation
    {
        echo "=================================="
        echo "Simulation ID : $sim_id"
        echo "Seed          : $seed"
        echo "Executable    : $VTOP"
        echo "Start time    : $(date)"
        echo "=================================="
        echo

        "$VTOP" +verilator+seed+"$seed"
        status=$?

        echo
        echo "=================================="
        echo "Exit status   : $status"
        echo "End time      : $(date)"
        echo "=================================="
    } >"$log_file" 2>"$err_file"

    # Determine simulation status
    local log_status="PASSED"

    # If process exited non-zero, mark FAILED
    if [[ $status -ne 0 ]]; then
        log_status="FAILED"
    else
        # Check for "TEST FAILED" in log
        if grep -q "TEST FAILED" "$log_file"; then
            log_status="FAILED"
        fi
    fi

    # Append final status to log
    {
        echo "=================================="
        echo "Simulation result: $log_status"
        echo "=================================="
    } >>"$log_file"

    # Print summary to console
    if [[ "$log_status" == "FAILED" ]]; then
        echo "[SIM $sim_id] FAILED (exit=$status)"
        cat "$err_file"
    else
        echo "[SIM $sim_id] PASSED"
        rm -f "$err_file"
    fi
}

############################################
# Launch simulations with concurrency limit
############################################
SIM_ID=1

while [[ $SIM_ID -le $NUM_SIMS || $RUNNING -gt 0 ]]; do

    # Launch new simulations if threads available
    while [[ $SIM_ID -le $NUM_SIMS && $RUNNING -lt $NUM_THREADS ]]; do
        SEED=$(( (RANDOM << 16 | RANDOM) % 2147483648 ))

        run_sim "$SIM_ID" "$SEED" &
        pid=$!

        JOB_PIDS[$pid]=$SIM_ID
        ((RUNNING++))

        echo "[SIM $SIM_ID] STARTED (PID=$pid, seed=$SEED)"

        ((SIM_ID++))
    done

    # Wait for any simulation to finish
    if [[ $RUNNING -gt 0 ]]; then
        wait -n -p finished_pid
        exit_code=$?

        finished_sim=${JOB_PIDS[$finished_pid]}

        unset JOB_PIDS[$finished_pid]
        ((RUNNING--))

        echo "----------------------------------"
        echo "[SIM $finished_sim] FINISHED (exit=$exit_code)"

        if [[ ${#JOB_PIDS[@]} -gt 0 ]]; then
            echo "Currently running:"
            for pid in "${!JOB_PIDS[@]}"; do
                echo "  SIM ${JOB_PIDS[$pid]} (PID=$pid)"
            done
        else
            echo "No simulations running"
        fi

        echo "----------------------------------"
    fi
done

echo "=================================="
echo "All simulations completed"
echo "Logs available in: $LOG_DIR"
echo "=================================="
