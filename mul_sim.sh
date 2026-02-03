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

TIMEOUT_FLAG="$LOG_DIR/.timeout"
rm -f "$TIMEOUT_FLAG"

############################################
# Result counters
############################################
PASS_COUNT=0
ERROR_COUNT=0
TIMEOUT_COUNT=0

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
        elif [[ $status -ne 0 ]]; then
            echo "Reason        : ERROR"
        fi
        echo "End time      : $(date)"
        echo "=================================="
    } >"$log_file" 2>"$err_file"

    local result="PASSED"

    if [[ $status -eq 124 ]]; then
        result="TIMEOUT"
        touch "$TIMEOUT_FLAG"
    elif [[ $status -ne 0 ]]; then
        result="ERROR"
    elif grep -q "TEST FAILED" "$log_file"; then
        result="ERROR"
    fi

    {
        echo "=================================="
        echo "Simulation result: $result"
        echo "=================================="
    } >>"$log_file"

    case "$result" in
        PASSED)
            echo "[SIM $sim_id] PASSED"
            rm -f "$err_file"
            exit 0
            ;;
        ERROR)
            echo "[SIM $sim_id] ERROR"
            cat "$err_file"
            exit 1
            ;;
        TIMEOUT)
            echo "[SIM $sim_id] TIMEOUT"
            cat "$err_file"
            exit 124
            ;;
    esac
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

        case "$exit_code" in
            0)   ((PASS_COUNT++)) ;;
            124) ((TIMEOUT_COUNT++)) ;;
            *)   ((ERROR_COUNT++)) ;;
        esac

        echo "----------------------------------"
        echo "[SIM $finished_sim] FINISHED (exit=$exit_code)"
        echo "----------------------------------"

        if [[ -f "$TIMEOUT_FLAG" ]]; then
            echo "ERROR: TIMEOUT detected — terminating remaining simulations"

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
TOTAL_CONSIDERED=$((PASS_COUNT + ERROR_COUNT))

if [[ $TOTAL_CONSIDERED -gt 0 ]]; then
    PASS_PERCENT=$(awk "BEGIN { printf \"%.2f\", ($PASS_COUNT / $TOTAL_CONSIDERED) * 100 }")
else
    PASS_PERCENT="N/A"
fi

echo "=================================="
echo "All simulations completed"
echo "Passed   : $PASS_COUNT"
echo "Errors   : $ERROR_COUNT"
echo "Timeouts : $TIMEOUT_COUNT (excluded from pass %)"
echo "Pass rate: ${PASS_PERCENT}%"
echo "Logs available in: $LOG_DIR"
echo "=================================="

# CI rule: any error OR timeout fails the job
[[ $ERROR_COUNT -eq 0 && $TIMEOUT_COUNT -eq 0 ]] && exit 0 || exit 1
