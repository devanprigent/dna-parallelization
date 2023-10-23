# ARGUMENTS
program="apm_openmp"

# SETTING
if [ -d "./scripts/logs" ]; then
    rm -r "./scripts/logs"
fi
mkdir -p "./scripts/logs"

# COMPILATION
gcc -o "$program" "./src/${program}.c" -fopenmp

# SCRIPTS
./scripts/script_compute.sh "$program"
python3 ./scripts/script_display.py "./scripts/logs/data.txt"

# CLEANING
rm "$program"