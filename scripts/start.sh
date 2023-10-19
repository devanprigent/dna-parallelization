# ARGUMENTS
program="apm_openmp"

# SETTING
rm -r "./scripts/logs"
mkdir -p "./scripts/logs"

# COMPILATION
gcc -o "$program" "./src/${program}.c" -fopenmp

# SCRIPTS
./scripts/script_compute.sh "$program"
python3 ./scripts/script_display.py

# CLEANING
rm "$program"