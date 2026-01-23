#!/usr/bin/env bash

set -u  # error on undefined vars

############################################
# Defaults
############################################
VTOP_NAME=""
NUM_SIMS=1
NUM_THREADS=1
SIM_TIMEOUT=3600   # seconds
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
        --timeout)
            SIM_TIMEOUT="$2"
            shift 2
            ;;
        *)
            echo "Unknown argument: $1"
            echo "Usage: $0 --vtop Vtop --sims N --threads T --timeout SEC"
            exit 1
            ;;
    esac
done

############################################
# Validation
############################################
if [[ -z "$VTOP_NAME" ]]; then
    echo "ERROR: --vtop is required"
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

FAIL_FLAG="$LOG_DIR/.fail"
rm -f "$FAIL_FLAG"

# NEW: result counters
PASS_COUNT=0
FAIL_COUNT=0

echo "=================================="
echo "Executable   : $VTOP"
echo "Simulations  : $NUM_SIMS"
echo "Threads      : $NUM_THREADS"
echo "Timeout (s)  : $SIM_TIMEOUT"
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
    local seed="$2"

    local log_file="$LOG_DIR/sim_${sim_id}.log"
    local err_file="$LOG_DIR/sim_${sim_id}.err"
    local status

    {
        echo "=================================="
        echo "Simulation ID : $sim_id"
        echo "Seed          : $seed"
        echo "Executable    : $VTOP"
        echo "Timeout (s)   : $SIM_TIMEOUT"
        echo "Start time    : $(date)"
        echo "=================================="
        echo

        timeout "$SIM_TIMEOUT" stdbuf -oL -eL "$VTOP" +verilator+seed+"$seed"
        status=$?

        echo
        echo "=================================="
        echo "Exit status   : $status"
        if [[ $status -eq 124 ]]; then
            echo "Reason        : TIMEOUT"
        fi
        echo "End time      : $(date)"
        echo "=================================="
    } >"$log_file" 2>"$err_file"

    local log_status="PASSED"

    if [[ $status -ne 0 ]]; then
        log_status="FAILED"
    elif grep -q "TEST FAILED" "$log_file"; then
        log_status="FAILED"
    fi

    {
        echo "=================================="
        echo "Simulation result: $log_status"
        echo "=================================="
    } >>"$log_file"

    if [[ "$log_status" == "FAILED" ]]; then
        echo "[SIM $sim_id] FAILED (exit=$status)"
        touch "$FAIL_FLAG"
        cat "$err_file"
        exit 1   # IMPORTANT: propagate failure to parent
    else
        echo "[SIM $sim_id] PASSED"
        rm -f "$err_file"
        exit 0
    fi
}

############################################
# Launch simulations with concurrency limit
############################################
SIM_ID=1

while [[ $SIM_ID -le $NUM_SIMS || $RUNNING -gt 0 ]]; do

    while [[ $SIM_ID -le $NUM_SIMS && $RUNNING -lt $NUM_THREADS ]]; do
        SEED=$(( (RANDOM << 16 | RANDOM) % 2147483648 ))

        run_sim "$SIM_ID" "$SEED" &
        pid=$!

        JOB_PIDS[$pid]=$SIM_ID
        ((RUNNING++))

        echo "[SIM $SIM_ID] STARTED (PID=$pid, seed=$SEED)"

        ((SIM_ID++))
    done

    if [[ $RUNNING -gt 0 ]]; then
        wait -n -p finished_pid
        exit_code=$?

        finished_sim="${JOB_PIDS[$finished_pid]:-UNKNOWN}"
        unset JOB_PIDS[$finished_pid]
        ((RUNNING--))

        if [[ $exit_code -eq 0 ]]; then
            ((PASS_COUNT++))
        else
            ((FAIL_COUNT++))
        fi

        echo "----------------------------------"
        echo "[SIM $finished_sim] FINISHED (exit=$exit_code)"
        echo "----------------------------------"

        if [[ -f "$FAIL_FLAG" ]]; then
            echo "ERROR: Failure or timeout detected, terminating remaining simulations"

            for pid in "${!JOB_PIDS[@]}"; do
                kill "$pid" 2>/dev/null || true
            done
            break
        fi
    fi
done

############################################
# Final status
############################################
TOTAL_RUN=$((PASS_COUNT + FAIL_COUNT))

PASS_PERCENT=$(awk "BEGIN { printf \"%.2f\", ($PASS_COUNT / $TOTAL_RUN) * 100 }")

echo "=================================="
echo "All simulations completed"
echo "Passed: $PASS_COUNT / $TOTAL_RUN (${PASS_PERCENT}%)"
echo "Failed: $FAIL_COUNT / $TOTAL_RUN"
echo "Logs available in: $LOG_DIR"
echo "=================================="

[[ $FAIL_COUNT -eq 0 ]] && exit 0 || exit 1
