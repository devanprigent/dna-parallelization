#!/bin/bash

# ARGUMENTS
if [ $# -ne 3 ]; then
  echo "Usage: 1_generate_data.sh <program> <result_file> <type_parallelization>"
  exit 1
fi

program=$1
result_file=$2
type_parallelization=$3

# SETTING
approximation_factor=1
dna_database="./dna/U00096.3.fasta"
pattern1="AAAAAAA"
nth_max=$(hwloc-calc --number-of core all)
result_folder="./scripts/logs/"
export GOMP_CPU_AFFINITY=$(hwloc-calc --physical-output --intersect PU --no-smt all)

# COMPUTING
for nb_th in $(seq $nth_max); do
    output_file="${result_folder}${program}_${approximation_factor}_${nb_th}.log"
    if [ "$type_parallelization" == "openmp" ]; then 
      export OMP_NUM_THREADS=$nb_th
      ./${program} $approximation_factor $dna_database $pattern1 > $output_file
    elif [ "$type_parallelization" == "mpi" ]; then
      mpirun -np 4 -hostfile "./src/machines" ./${program} 1 $dna_database $pattern1 > $output_file
    fi
done

# DISPLAYING RESULTS
seq_time=$(grep 'APM done in' ${result_folder}${program}_${approximation_factor}_1.log | awk '{print $4}')
seq_time_float=$(echo "$seq_time" | bc -l)
echo "$program" > $result_file
echo "tempseq $seq_time" >> $result_file 
echo "nbprocs time speedup" >> $result_file
for nb_th in $(seq $nth_max); do
    th_time=$(grep 'APM done in' ${result_folder}${program}_${approximation_factor}_${nb_th}.log | awk '{print $4}')
    th_time_float=$(echo "$th_time" | bc -l)
    speedup=$(bc -l <<< "$seq_time_float / $th_time_float")
    echo -e "$nb_th, $th_time, $speedup" >> $result_file
done
