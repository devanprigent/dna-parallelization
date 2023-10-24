#!/bin/bash

# ARGUMENTS
if [ $# -ne 4 ]; then
  echo "Usage: start.sh <type_parallelization> <nb_executions> <scheduling> <chunk_size>"
  exit 1
fi

type_parallelization=$1
nb_executions=$2
scheduling=$3
chunk_size=$4

# VARIABLES
program=""
nthreads=$(nproc)
ncores=$(echo "$nthreads/2" | bc)
pattern_path="./Report/data/working_${type_parallelization}_${ncores}_cores_${scheduling}_${chunk_size}_chunk"

# SETTING
if [ -d "./scripts/logs" ]; then
    rm -r "./scripts/logs"
fi
mkdir -p "./scripts/logs"

# COMPILATION
echo "----------------------------"
echo "STEP 1 : COMPILATION"
if [ "$type_parallelization" == "openmp" ]; then
    program="apm_openmp"
    gcc -o "apm_openmp" "./src/apm_openmp.c" -fopenmp -DSCHEDULING=$scheduling -DCHUNK_SIZE=$chunk_size
elif [ "$type_parallelization" == "mpi" ]; then
    program="apm_mpi"
    mpicc -o "apm_mpi" "./src/apm_mpi.c"
else 
    echo "[ERROR] This type of parallelization is not included."
    echo "----------------------------"
    exit 1
fi
echo "[INFO] END COMPILATION"

# SCRIPTS
echo "----------------------------"
echo "[INFO] START PERFORMANCE MESUREMENT"
echo "[INFO] TYPE OF PARALLELIZATION = ${type_parallelization} ; NUMBER OF EXECUTIONS = ${nb_executions} ; SCHEDULING = ${scheduling} ; CHUNK SIZE = ${chunk_size}"

## GENERATE DATA FILES WITH SEVERAL EXECUTIONS
echo "----------------------------"
echo "STEP 2 : COMPUTING DATA"
for ((i=1; i<$nb_executions+1; i++))
do
    output_file="${pattern_path}_v${i}.txt"
    ./scripts/1_generate_data.sh "$program" "$output_file" "$type_parallelization"
    echo "[INFO] EXECUTION NUMBER ${i} DONE"
done
echo "[INFO] END COMPUTING DATA"

## GATHER ALL DATA IN ONE FILE
echo "----------------------------"
echo "STEP 3 : FORMATING DATA"
python3 ./scripts/2_format_data.py "$pattern_path" $nb_executions
echo "[INFO] END FORMATING DATA"

## DISPLAY DATA
echo "----------------------------"
echo "STEP 4 : DISPLAYING DATA"
data_file="${pattern_path}_final.txt"
python3 ./scripts/3_display_data.py "$data_file" "$ncores" "$type_parallelization" "$nb_executions" "$scheduling" "$chunk_size" 
echo "[INFO] END DISPLAYING DATA"

# CLEANING
echo "----------------------------"
rm "$program"
