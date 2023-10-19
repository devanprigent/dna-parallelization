#!/bin/bash
# Script used to compute speedup in OpenMp accelerated applciations using 1 to N cores of your CPU.

# ARGUMENTS
if [ $# -ne 1 ]; then
  echo "Usage: speedup.sh <program>"
  exit 1
fi

# SETTING
program=$1
approximation_factor=20
dna_database="./dna/small_chrY.fa"
pattern1="./dna/line_chrY.fa"

nth_max=$(hwloc-calc --number-of core all)
result_folder="./scripts/logs/"
result_file="./scripts/logs/data.txt"
#nth_max=$(nproc)
export GOMP_CPU_AFFINITY=$(hwloc-calc --physical-output --intersect PU --no-smt all)

# COMPUTING
for nb_th in $(seq $nth_max); do
    export OMP_NUM_THREADS=$nb_th
    ./${program} $approximation_factor $dna_database $pattern1 |tee ${result_folder}${program}_${approximation_factor}_${nb_th}.log
done

# DISPLAYING RESULTS
seq_time=$(grep 'APM done in' ${result_folder}${program}_${approximation_factor}_1.log | awk '{print $4}')
seq_time_float=$(echo "$seq_time" | bc -l)

echo "$program" > $result_file
echo "tempseq $seq_time" >> $result_file 
echo "nbprocs temps par speedup" >> $result_file
for nb_th in $(seq $nth_max); do
    th_time=$(grep 'APM done in' ${result_folder}${program}_${approximation_factor}_${nb_th}.log | awk '{print $4}')
    th_time_float=$(echo "$th_time" | bc -l)
    speedup=$(bc -l <<< "$seq_time_float / $th_time_float")
    echo -e "$nb_th, $th_time, $speedup" >> $result_file
done
