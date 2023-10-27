#!/bin/bash

# ARGUMENTS
if [ $# -ne 5 ]; then
  echo "Usage: start_openmp_mpi.sh <nb_executions> <scheduling> <chunk_size> <nb_hosts_max> <nb_threads_max_per_host>"
  exit 1
else
  nb_executions=$1
  scheduling=$2
  chunk_size=$3
  nb_hosts_max=$4
  nb_threads_max_per_host=$5
fi

# VARIABLES
nhosts=$(wc -l "./src/machines" | awk '{print $1}')
type_parallelization="openmpi"
program="apm_openmp_mpi"
pattern_path="./Report/data/${type_parallelization}_${scheduling}_${chunk_size}_chunk"

# SETTING
if [ -d "./scripts/logs" ]; then
    rm -r "./scripts/logs"
fi
mkdir -p "./scripts/logs"

# COMPILATION
echo "----------------------------"
echo "[INFO] START COMPILATION"
mpicc -fopenmp -o "$program" "./src/${program}.c" -DSCHEDULING=$scheduling -DCHUNK_SIZE=$chunk_size
echo "[INFO] COMPILATED"

# SCRIPTS
echo "----------------------------"
echo "[INFO] START PERFORMANCE MEASUREMENT"
echo "[INFO] TYPE OF PARALLELIZATION = ${type_parallelization} ; NUMBER OF EXECUTIONS = ${nb_executions} ; SCHEDULING = ${scheduling} ; CHUNK SIZE = ${chunk_size} ; NUMBER OF PROCS = ${nprocs}"

## GENERATE DATA FILES WITH SEVERAL EXECUTIONS
echo "----------------------------"
echo "[INFO] START COMPUTING DATA"
output_file="${pattern_path}_final.txt"
./scripts/openmpi/generate_data_openmpi.sh "$program" "$output_file" $nb_hosts_max $nb_threads_max_per_host
echo "[INFO] END COMPUTING DATA"

## DISPLAY DATA
echo "----------------------------"
echo "[INFO] START DISPLAYING DATA"
python3 ./scripts/common/display_data_openmp_mpi.py "$output_file" "$ncores" "$type_parallelization" "$nb_executions" "$scheduling" "$chunk_size" "$nhosts"
echo "[INFO] END DISPLAYING DATA"

# CLEANING
echo "----------------------------"
rm "$program"
