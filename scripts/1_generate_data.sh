#!/bin/bash

# ARGUMENTS
if [ $# -lt 3 ]; then
  echo "Usage: 1_generate_data.sh <program> <result_file> <type_parallelization> <nprocs>"
  exit 1
fi

program=$1
result_file=$2
type_parallelization=$3
nprocs=$4

# SETTING
approximation_factor=1
dna_database="./dna/U00096.3.fasta"
pattern1="AAAAAAA"
result_folder="./scripts/logs/"
export GOMP_CPU_AFFINITY=$(hwloc-calc --physical-output --intersect PU --no-smt all)

# COMPUTING
nth_max=0
if [ "$type_parallelization" == "openmp" ]; then
  nth_max=$(hwloc-calc --number-of core all)
elif [ "$type_parallelization" == "mpi" ]; then
  nth_max=$nprocs
elif [ "$type_parallelization" == "openmpi" ]; then
  nth_max=$(hwloc-calc --number-of core all)
fi

# COMPUTING
for nb_th in $(seq $nth_max); do
    if [ "$type_parallelization" == "openmp" ]; then
      export OMP_NUM_THREADS=$nb_th
      ./${program} $approximation_factor $dna_database $pattern1 > "${result_folder}${program}_${approximation_factor}_${nb_th}.log"
    elif [ "$type_parallelization" == "mpi" ]; then
      mpirun -np $nb_th -hostfile "./src/machines" ./${program} 1 $dna_database $pattern1 > "${result_folder}${program}_${approximation_factor}_${nb_th}.log"
    elif [ "$type_parallelization" == "openmpi" ]; then
      export OMP_NUM_THREADS=$nb_th
      mpirun -np $nprocs -hostfile "./src/machines" ./${program} 1 $dna_database $pattern1 > "${result_folder}${program}_${approximation_factor}_${nb_th}.log"
    fi
done

# DISPLAYING RESULTS
pattern="${result_folder}${program}_${approximation_factor}"
path="${pattern}_1.log"
seq_time=$(grep 'APM done in' $path | awk '{print $4}')
seq_time_float=$(echo "$seq_time" | bc -l)
echo "$program" > $result_file
echo "tempseq $seq_time" >> $result_file 
echo "nbprocs time speedup" >> $result_file
for nb_th in $(seq $nth_max); do
    path="${pattern}_${nb_th}.log"
    th_time=$(grep 'APM done in' ${path}| awk '{print $4}')
    th_time_float=$(echo "$th_time" | bc -l)
    speedup=$(bc -l <<< "$seq_time_float / $th_time_float")
    echo -e "$nb_th, $th_time, $speedup" >> $result_file
done
