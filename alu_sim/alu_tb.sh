#!/bin/bash

################################################
#               Default Values                 #
################################################

test="I"
targeted=0
maxsims=10
min_cover=1
seed=1

custom_test=0
custom_seed=0
endtest_arg=0
const_start_test=0
start_test=0
end_test=26

mulsim=1
mulsim_count=1

getwave=""

isSepALU="UNI_ALU"

alufolder="unified"
main_log="custom"

RED="\e[31m"
GREEN="\e[32m"
RESET="\e[0m"

################################################
#                    Arrays                    #
################################################
testlist=("i" "s" "d" "fp" "all")
timeout_arr=("1" "5" "8")
# testnum_arr=("10" "11" "12")
# testnum_arr=("15" "15" "15")
testnum_arr=("20" "22" "24")
num_of_input=0                  
instr_name=(
    "int_add"       "int_sub"       "int_mul"
    "int_mulh"      "int_mulsu"     "int_mulu"
    "int_div"       "int_rem"       "int_divu"
    "int_remu"      "int_lt"        "int_ltu"
    "int_gteq"      "int_gtequ"     "int_eq"
    "int_neq"       "int_xor"       "int_or"
    "int_and"       "int_sll"       "int_srl"
    "int_sra"       
    
    "movIntToS"     "convIntToS"    "convIntToD"    
    "convUIntToS"   "convUIntToD"
    
    "s_madd"        "s_msub"        "s_nmadd"
    "s_nmsub"       "s_add"         "s_sub"
    "s_mul"         "s_div"         "s_sqrt"
    "s_lteq"        "s_lt"          "s_eq"
    "s_sgnjx"       "s_sgnjn"       "s_sgnj"
    "s_min"         "s_max"

    "movStoInt"     "convStoD"      "s_class"
    "convStoInt"    "convStoUInt"

    "d_madd"        "d_msub"        "d_nmadd"
    "d_nmsub"       "d_add"         "d_sub"
    "d_mul"         "d_div"         "d_sqrt"
    "d_lteq"        "d_lt"          "d_eq"
    "d_sgnjx"       "d_sgnjn"       "d_sgnj"
    "d_min"         "d_max"

    "convDtoS"      "d_class"       "convDtoInt"
    "convDtoUInt"
)

################################################
#                   Argument                   #
################################################

while [[ $# -gt 0 ]]; do

    case "$1" in
        --test)
            test="$2"
            shift 2
            ;;
        --maxsim)
            maxsims="$2"
            shift 2
            ;;
        --mincov)
            min_cover="$2"
            shift 2
            ;;
        --targ)
            targeted=1
            shift 1
            ;; 
        --sep-alu)
            isSepALU="SEP_ALU"
            alufolder="separate"
            shift 1
            ;;
        --start)
            const_start_test=$2
            start_test=$2
            custom_test=1
            shift 2
            ;;
        --end)
            end_test=$2
            endtest_arg=1
            shift 2
            ;;
        --seed)
            seed=$2
            custom_seed=1
            shift 2
            ;;
        --sims)
            mulsim=$2
            shift 2
            ;;
        --wave)
            getwave="+wave"
            shift 1
            ;;
        *)  
            echo "Unknown Argument: $1"
            echo "--test I --maxsim M --mincov N --targ"
            exit 1
            ;;
    esac

done

################################################
#                  Validation                  #
################################################

if [[ ! $maxsims -gt 0 ]]; then
    echo "--sims accepts positive integer only"
    exit 1
fi

if [[ $custom_test -eq 0 ]]; then
    case "${test,,}" in
        "i")
            const_start_test=0
            start_test=0
            end_test=26
            main_log="int"
            ;;
        "s")
            const_start_test=27
            start_test=27
            end_test=48
            main_log="single"
            ;;
        "d")
            const_start_test=49
            start_test=49
            end_test=69
            main_log="double"
            ;;
        "fp")
            const_start_test=27
            start_test=27
            end_test=69
            main_log="fp"
            ;;
        "all")
            const_start_test=0
            start_test=0
            end_test=69
            main_log="all"
            ;;
        *)
            echo "Invalid --test argument"
            echo "Choose I      for Integer"
            echo "       S      for Single-Precision"
            echo "       D      for Double-Precision"
            echo "       FP     for Both Single and Double"
            echo "       All    for Integer, Single, and Double"
            exit 1
            ;;
    esac
fi

if [[ $endtest_arg -eq 0 && $custom_test -ne 0 ]];then
    end_test=$start_test
fi

################################################
#                  Directories                 #
################################################
datatype_arr=("integer" "single" "double" "custom")
log_dir="sim_logs"
wave_dir="waves"
datatype="int"
for dtype in "${datatype_arr[@]}"; do
    mkdir -p "$log_dir/$alufolder/${dtype}"
    mkdir -p "$wave_dir/$alufolder/${dtype}"
done

################################################
#                   Functions                  #
################################################
cleanup() {
    echo
    echo "Killing all the simulations"
    echo
    pkill -f "V${isSepALU}"
    exit 1
}

compile_alu() {
    echo "COMPILING ALU TESTBENCH"
    echo
    verilator -f alu_args +define+$isSepALU --prefix V$isSepALU
    if [ $? -ne 0 ]; then
        echo -e "\nVERILATOR COMPILE ERROR\n"
        exit 1
    fi
}


# NOTE: 0 - Means 1 Input; 
#     : 1 - Means 2 Inputs; 
#     : 2 - Means 3 Inputs; 
get_inputnum() {
    case 1 in
        $(( start_test <= 21 || (start_test <= 43 && start_test >= 31) || (start_test <= 65 && start_test >= 53) )))
            num_of_input=1
            ;;
        $(( (start_test <= 26 && start_test >= 22) || (start_test <= 48 && start_test >= 44) || ( start_test <= 69 && start_test >= 66))))
            num_of_input=0
            ;;
        *)
            num_of_input=2
            ;;
    esac
}

get_datatype() {

    if [[ $custom_test -ne 0 ]]; then
        datatype="${datatype_arr[3]}"
    else
        case 1 in
            $(( start_test <= 26 )))
                datatype="${datatype_arr[0]}"
                ;;
            $(( start_test <= 48 && start_test >= 27 )))
                datatype="${datatype_arr[1]}"
                ;;
            *)
                datatype="${datatype_arr[2]}"
                ;;
        esac
    fi

}

run_sim() {
    local sim_name="$1"
    local test_code="$2"
    local test_num="$3"
    local timeout="$4"
    local seed="$5"
    local datatype="$6"
    local log_file="$log_dir/$alufolder/${datatype}/${sim_name}.log"
    local wave_file="$wave_dir/$alufolder/${datatype}/${sim_name}.fst"

    local result="PASSED"
    local cov_result="PASSED"
    local status
    
    {
        echo "===================================================="
        echo "Instruction       : $sim_name"
        echo "Seed              : $seed"
        echo "Start Time        : $(date)"
        echo "===================================================="
        echo

        stdbuf -oL -eL "$vtop" "$getwave" +wname="$wave_file" +tcode="$test_code" +tnum="$test_num" +timeout="$timeout" +mincov="$min_cover" +verilator+seed+"$seed"
        status=$?

    } &> "$log_file" 

    if [[ $status -ne 0 ]]; then
        result="TIMEOUT"
    elif ! grep -q "Passing Percentage  = 100.0000%" "$log_file"; then
        result="FAILED"
    fi

    if grep -q "NOT COVERED" "$log_file"; then
        cov_result="FAILED"
    fi

    {
        echo
        echo "===================================================="
        echo "Accuracy Result   : $result"
        echo "Coverage Result   : $cov_result"
        echo "Seed              : $seed"
        echo "End Time          : $(date)"
        echo "===================================================="
    } >> "$log_file"

    local message

    case "$result" in
        PASSED)
            echo -n -e "[SIM $sim_name] Accuracy: ${GREEN}PASSED${RESET} "
            ;;
        FAILED)
            echo -n -e "[SIM $sim_name] Accuracy: ${RED}FAILED${RESET}"
            ;;
        TIMEOUT)
            echo -e "[SIM $sim_name] Accuracy: ${RED}TIMEOUT${RESET}"
            exit 124
            ;;
    esac

    case "$cov_result" in
        PASSED)
            echo -e " Coverage: ${GREEN}PASSED${RESET} "
            ;;
        FAILED)
            echo -e " Coverage: ${RED}FAILED${RESET}"
            ;;
    esac

    if [[ $result != "PASSED" ]]; then
        exit 1
    else
        exit 0
    fi

}



################################################
#              SIMULATION PROPER               #
################################################
trap cleanup SIGINT

vtop="obj_dir/V${isSepALU}"

declare -A pid_arr
running_test=0
pass_count=0
failed_count=0
timeout_count=0

(( mulsim++ ))

{
    compile_alu

    echo
    echo "===================================================="
    echo "Executable        : Valu_tb"
    echo "Simulations       : $((mulsim - 1))"
    echo "Concurrent Sims   : $maxsims"
    echo "Log directory     : $log_dir"
    echo "Wave directory    : $wave_dir"
    echo "===================================================="



    while [[ ( ( ! $start_test -gt $end_test ) && ( $mulsim_count -lt $mulsim ) ) || $running_test -gt 0 ]]; do
        
        while [[ ( ! $start_test -gt $end_test ) && $running_test -lt $maxsims ]]; do
            
            if [[ $custom_seed -eq 0 ]]; then
                seed=$(($SRANDOM % 2147483648))
            fi

            get_datatype
            get_inputnum

            run_sim "${instr_name[$start_test]}_$mulsim_count" "$start_test" "${testnum_arr[$num_of_input]}" "${timeout_arr[$num_of_input]}" "$seed" "$datatype" &
            pid=$!

            pid_arr[$pid]="${instr_name[$start_test]}"
            
            (( running_test++ ))

            echo "[SIM ${instr_name[$start_test]}_$mulsim_count] STARTED (PID=$pid, InstrCode=$start_test, seed=$seed)"

            (( start_test++ ))

            if [[ ( $start_test -gt $end_test ) ]]; then
                (( mulsim_count++ ))
            fi

            if [[ ( $start_test -gt $end_test ) && ( $mulsim_count -lt $mulsim ) ]]; then
                start_test=$const_start_test
            fi

        done

        if [[ $running_test -gt 0 ]]; then
            wait -n -p finished_pid
            exit_code=$?

            finished_sim="${pid_arr[$finished_pid]:-UNKNOWN}"
            unset JOB_PIDS[$finished_pid]
            ((running_test--))

            case "$exit_code" in
                0)   ((pass_count++)) ;;
                124) ((timeout_count++)) ;;
                *)   ((failed_count++)) ;;
            esac
        fi

    done


    ################################################
    #                 FINAL STATUS                 #
    ################################################
    total_considered=$((pass_count + failed_count))

    if [[ $total_considered -gt 0 ]]; then
        pass_percent=$(awk "BEGIN { printf \"%.2f\", ($pass_count / $total_considered) * 100 }")
    else
        pass_percent="N/A"
    fi

    echo "===================================================="
    echo "All simulations completed"
    echo "Passed            : $pass_count"
    echo "Failed            : $failed_count"
    echo "Timeouts          : $timeout_count (excluded from pass %)"
    echo "Pass rate         : ${pass_percent}%"
    echo "Logs available in : $log_dir"
    echo "Waves available in: $wave_dir"
    echo "===================================================="
} 2>&1 | tee "sim_logs/${alufolder}_${main_log}.ansi" 