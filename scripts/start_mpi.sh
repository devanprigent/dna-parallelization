#!/bin/bash

# ARGUMENTS
if [ $# -ne 2 ]; then
  echo "Usage: start_mpi.sh <nb_executions> <nprocs>"
  exit 1
fi

nb_executions=$1
nprocs=$2

# VARIABLES
nhosts=$(wc -l "./src/machines" | awk '{print $1}')
type_parallelization="mpi"
program="apm_mpi"
nthreads=$(nproc)
ncores=$(echo "$nthreads/2" | bc)
pattern_path="./Report/data/working_${type_parallelization}_${ncores}_cores_${nprocs}_procs"

# SETTING
if [ -d "./scripts/logs" ]; then
    rm -r "./scripts/logs"
fi
mkdir -p "./scripts/logs"

# COMPILATION
mpicc -o "$program" "./src/${program}.c"

# SCRIPTS
echo "----------------------------"
echo "[INFO] START PERFORMANCE MEASUREMENT"
echo "[INFO] TYPE OF PARALLELIZATION = ${type_parallelization} ; NUMBER OF PROCS = ${nprocs}"

## GENERATE DATA FILES WITH SEVERAL EXECUTIONS
echo "----------------------------"
echo "[INFO] START COMPUTING DATA"
for ((i=1; i<$nb_executions+1; i++))
do
    output_file="${pattern_path}_v${i}.txt"
    ./scripts/1_generate_data.sh "$program" "$output_file" "$type_parallelization" $nprocs
    echo "[INFO] EXECUTION NUMBER ${i} DONE"
done
echo "[INFO] END COMPUTING DATA"

## GATHER ALL DATA IN ONE FILE
echo "----------------------------"
echo "[INFO] START FORMATING DATA"
python3 ./scripts/2_format_data.py "$pattern_path" $nb_executions
echo "[INFO] END FORMATING DATA"

## DISPLAY DATA
echo "----------------------------"
echo "[INFO] START DISPLAYING DATA"
data_file="${pattern_path}_final.txt"
python3 ./scripts/3_display_data.py "$data_file" "$ncores" "$type_parallelization" "$nb_executions" "$nprocs" "$nhosts"
echo "[INFO] END DISPLAYING DATA"

# CLEANING
echo "----------------------------"
rm "$program"
