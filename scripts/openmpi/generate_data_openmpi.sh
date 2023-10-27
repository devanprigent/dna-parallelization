#!/bin/bash

# ARGUMENTS
if [ $# -ne 4 ]; then
    echo "Usage: 1_generate_data.sh <program> <result_file> <nb_hosts_max> <nb_threads_max_per_host>"
    exit 1
else
    program=$1
    result_file=$2
    nb_hosts_max=$3
    nb_threads_max_per_host=$4
fi

# SETTING
approximation_factor=1
dna_database="./dna/U00096.3.fasta"
pattern_dna="./dna/line_chrY.fa"
result_folder="./scripts/logs/"

# COMPUTING
for nb_hosts in $(seq $nb_hosts_max); do
    for nb_threads_per_host in $(seq $nb_threads_max_per_host); do
        mpirun -np $nb_hosts -hostfile "./src/machines" ./${program} $nb_threads_per_host $approximation_factor $dna_database $pattern_dna > "${result_folder}${program}_${nb_hosts}_${nb_threads_per_host}.log"
    done
done

# DISPLAYING RESULTS
pattern="${result_folder}${program}"
path="${pattern}_1_1.log"
seq_time=$(grep 'APM done in' $path | awk '{print $4}')
seq_time_float=$(echo "$seq_time" | bc -l)
echo "$program" > $result_file
echo "tempseq $seq_time" >> $result_file 
echo "nb_hosts nb_threads_per_host time speedup" >> $result_file

for nb_hosts in $(seq $nb_hosts_max); do
    for nb_threads_per_host in $(seq $nb_threads_max_per_host); do
        path="${pattern}_${nb_hosts}_${nb_threads_per_host}.log"
        th_time=$(grep 'APM done in' ${path}| awk '{print $4}')
        th_time_float=$(echo "$th_time" | bc -l)     
        speedup=$(bc -l <<< "$seq_time_float / $th_time_float")
        echo -e "$nb_hosts,$nb_threads_per_host, $th_time, $speedup" >> $result_file
    done
done
