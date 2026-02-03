#!/usr/bin/env bash
set -u

############################################
# Defaults
############################################
VTOP_LIST=""
NUM_SIMS=1
NUM_THREADS=1
SIM_TIMEOUT=3600
OBJ_DIR="./obj_dir"
TOP_LOG_DIR="sim_logs"

SUMMARY_TAG="run"
RERUN_SIM=""

SUMMARY_BASE_DIR="$TOP_LOG_DIR/Simulation_Summaries"
SUMMARY_DIR=""

############################################
# Argument parsing
############################################
while [[ $# -gt 0 ]]; do
    case "$1" in
        --vtop-list)   VTOP_LIST="$2"; shift 2 ;;
        --sims)        NUM_SIMS="$2"; shift 2 ;;
        --threads)     NUM_THREADS="$2"; shift 2 ;;
        --timeout)     SIM_TIMEOUT="$2"; shift 2 ;;
        --summary-tag) SUMMARY_TAG="$2"; shift 2 ;;
        --rerun-sim)   RERUN_SIM="$2"; shift 2 ;;
        *)
            echo "Unknown argument: $1"
            exit 1
            ;;
    esac
done

[[ -z "$VTOP_LIST" ]] && { echo "ERROR: --vtop-list required"; exit 1; }

IFS=',' read -r -a VTOPS <<< "$VTOP_LIST"
NUM_VTOPS=${#VTOPS[@]}

############################################
# Directories
############################################
SUMMARY_DIR="$SUMMARY_BASE_DIR/$SUMMARY_TAG"

mkdir -p "$TOP_LOG_DIR" "$SUMMARY_DIR"

for v in "${VTOPS[@]}"; do
    [[ ! -x "$OBJ_DIR/$v" ]] && {
        echo "ERROR: $OBJ_DIR/$v not executable"
        exit 1
    }
    mkdir -p "$TOP_LOG_DIR/$v"
done

############################################
# Determine sim list
############################################
declare -a SIM_IDS
if [[ -n "$RERUN_SIM" ]]; then
    SIM_IDS=("$RERUN_SIM")
else
    for ((i=1; i<=NUM_SIMS; i++)); do
        SIM_IDS+=("$i")
    done
fi

############################################
# Shared seeds per sim
############################################
declare -A SIM_SEEDS
declare -A SIM_DONE_COUNT
declare -A SIM_RESULT

for sim_id in "${SIM_IDS[@]}"; do
    SIM_SEEDS[$sim_id]=$(( (RANDOM << 16 | RANDOM) & 0x7fffffff ))
    SIM_DONE_COUNT[$sim_id]=0
    SIM_RESULT[$sim_id]="PASSED"

    SUMMARY_FILE="$SUMMARY_DIR/SimulationSummary_${sim_id}.txt"

    {
        echo "=================================="
        echo "Simulation Summary"
        echo "Simulation ID : $sim_id"
        echo "Seed          : ${SIM_SEEDS[$sim_id]}"
        echo "Tag           : $SUMMARY_TAG"
        echo "Start time    : $(date)"
        echo "=================================="
        echo
        echo "VTOP RESULTS"
        echo "----------------------------------"
    } >"$SUMMARY_FILE"
done

############################################
# Job queue
############################################
declare -a JOB_QUEUE
for sim_id in "${SIM_IDS[@]}"; do
    for v in "${VTOPS[@]}"; do
        JOB_QUEUE+=("$v:$sim_id")
    done
done

############################################
# Counters
############################################
PASS=0 ERROR=0 TIMEOUT=0
RUNNING=0 JOB_INDEX=0
declare -A PID_MAP

############################################
# Simulation runner
############################################
run_sim() {
    local vtop="$1"
    local sim_id="$2"
    local seed="${SIM_SEEDS[$sim_id]}"

    local exe="$OBJ_DIR/$vtop"
    local log="$TOP_LOG_DIR/$vtop/sim_${sim_id}.log"
    local err="$TOP_LOG_DIR/$vtop/sim_${sim_id}.err"
    local status

    {
        echo "=================================="
        echo "VTOP          : $vtop"
        echo "Simulation ID : $sim_id"
        echo "Seed          : $seed"
        echo "Executable    : $exe"
        echo "Start time    : $(date)"
        echo "=================================="
        echo

        timeout "$SIM_TIMEOUT" stdbuf -oL -eL \
            "$exe" +verilator+seed+"$seed"

        status=$?

        echo
        echo "=================================="
        echo "Exit status   : $status"
        [[ $status -eq 124 ]] && echo "Reason        : TIMEOUT"
        [[ $status -ne 0 && $status -ne 124 ]] && echo "Reason        : ERROR"
        [[ $status -eq 0 ]] && echo "Reason        : PASSED"
        echo "End time      : $(date)"
        echo "=================================="
    } >"$log" 2>"$err"

    [[ $status -eq 0 ]] && rm -f "$err"
    exit "$status"
}

############################################
# Scheduler
############################################
echo "=================================="
echo "Summary tag : $SUMMARY_TAG"
echo "Summary dir : $SUMMARY_DIR"
echo "Threads     : $NUM_THREADS"
echo "Sim IDs     : ${SIM_IDS[*]}"
echo "Vtops       : ${VTOPS[*]}"
echo "=================================="

while [[ $JOB_INDEX -lt ${#JOB_QUEUE[@]} || $RUNNING -gt 0 ]]; do
    while [[ $RUNNING -lt $NUM_THREADS && $JOB_INDEX -lt ${#JOB_QUEUE[@]} ]]; do
        job="${JOB_QUEUE[$JOB_INDEX]}"
        vtop="${job%%:*}"
        sim_id="${job##*:}"
        seed="${SIM_SEEDS[$sim_id]}"

        echo "[START] sim_$sim_id  $vtop  seed=$seed"

        run_sim "$vtop" "$sim_id" &
        pid=$!
        PID_MAP[$pid]="$vtop:$sim_id"
        ((RUNNING++))
        ((JOB_INDEX++))
    done

    wait -n -p finished_pid
    exit_code=$?

    job="${PID_MAP[$finished_pid]}"
    unset PID_MAP[$finished_pid]
    ((RUNNING--))

    vtop="${job%%:*}"
    sim_id="${job##*:}"
    summary="$SUMMARY_DIR/SimulationSummary_${sim_id}.txt"

    case "$exit_code" in
        0)   result="PASSED"; ((PASS++)) ;;
        124) result="TIMEOUT"; ((TIMEOUT++)); SIM_RESULT[$sim_id]="FAILED" ;;
        *)   result="ERROR"; ((ERROR++)); SIM_RESULT[$sim_id]="FAILED" ;;
    esac

    echo "[DONE ] sim_$sim_id  $vtop -> $result"
    echo "$(printf '%-14s' "$vtop") : $result" >>"$summary"

    ((SIM_DONE_COUNT[$sim_id]++))
    if [[ ${SIM_DONE_COUNT[$sim_id]} -eq $NUM_VTOPS ]]; then
        {
            echo
            echo "End time : $(date)"
            echo "=================================="
        } >>"$summary"
    fi
done

############################################
# Master summary
############################################
MASTER="$SUMMARY_DIR/MasterSimulationSummary.txt"

{
    echo "=================================="
    echo "MASTER SIMULATION SUMMARY"
    echo "Tag     : $SUMMARY_TAG"
    echo "Vtops   : ${VTOPS[*]}"
    echo "Threads : $NUM_THREADS"
    echo "=================================="
    echo
    echo "SIM RESULTS"
    echo "----------------------------------"
    for sim_id in "${SIM_IDS[@]}"; do
        printf "Sim %-4s | Seed %-10s | %s\n" \
            "$sim_id" "${SIM_SEEDS[$sim_id]}" "${SIM_RESULT[$sim_id]}"
    done
    echo
    echo "Details:"
    for sim_id in "${SIM_IDS[@]}"; do
        echo "  $SUMMARY_DIR/SimulationSummary_${sim_id}.txt"
    done
    echo "=================================="
} >"$MASTER"

############################################
# Final status
############################################
echo
echo "Master summary: $MASTER"
echo "Passed   : $PASS"
echo "Errors   : $ERROR"
echo "Timeouts : $TIMEOUT"

[[ $ERROR -eq 0 && $TIMEOUT -eq 0 ]] && exit 0 || exit 1
