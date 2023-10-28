# OpenMP
./scripts/openmp/start_openmp.sh 10 "static" 1
./scripts/openmp/start_openmp.sh 10 "static" 2
./scripts/openmp/start_openmp.sh 10 "static" 3
./scripts/openmp/start_openmp.sh 10 "static" 1024
./scripts/openmp/start_openmp.sh 10 "dynamic" 1
./scripts/openmp/start_openmp.sh 10 "dynamic" 2
./scripts/openmp/start_openmp.sh 10 "dynamic" 3
./scripts/openmp/start_openmp.sh 10 "dynamic" 1024
./scripts/openmp/start_openmp.sh 10 "guided" 1
./scripts/openmp/start_openmp.sh 10 "guided" 2
./scripts/openmp/start_openmp.sh 10 "guided" 3
./scripts/openmp/start_openmp.sh 10 "guided" 1024

# MPI
./scripts/mpi/start_mpi.sh 10 24

# OpenMPI
./scripts/openmpi/start_openmp_mpi.sh 10 24
