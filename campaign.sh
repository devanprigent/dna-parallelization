# OpenMP
# ./scripts/start_openmp.sh 10 "static" 1
# ./scripts/start_openmp.sh 10 "static" 2
# ./scripts/start_openmp.sh 10 "static" 3
# ./scripts/start_openmp.sh 10 "static" 1024
# ./scripts/start_openmp.sh 10 "dynamic" 1
# ./scripts/start_openmp.sh 10 "dynamic" 2
# ./scripts/start_openmp.sh 10 "dynamic" 3
# ./scripts/start_openmp.sh 10 "dynamic" 1024
# ./scripts/start_openmp.sh 10 "guided" 1
# ./scripts/start_openmp.sh 10 "guided" 2
# ./scripts/start_openmp.sh 10 "guided" 3
# ./scripts/start_openmp.sh 10 "guided" 1024

# MPI
for ((i=24; i>=4; i--))
do
    ./scripts/start_mpi.sh 5 $i
  echo $i
done