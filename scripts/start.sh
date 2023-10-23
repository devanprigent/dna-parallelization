# ARGUMENTS
program="apm_openmp"

# SETTING
if [ -d "./scripts/logs" ]; then
    rm -r "./scripts/logs"
fi
mkdir -p "./scripts/logs"

# COMPILATION
gcc -o "$program" "./src/${program}.c" -fopenmp

# VARIABLES
nthreads=$(nproc)
ncores=$(echo "$nthreads/2" | bc)
schedule="guided"
pattern_path="./Report/data/working_openmp_${ncores}_cores_${schedule}"
nb_executions=5

# SCRIPTS

## GENERATE DATA FILES WITH SEVERAL EXECUTIONS
echo "----------------------------"
echo "[INFO] START COMPUTING DATA"
for ((i=1; i<$nb_executions+1; i++))
do
    output_file="${pattern_path}_v${i}.txt"
    ./scripts/1_generate_data.sh "$program" "$output_file"
    echo "[INFO] EXECUTION NUMBER ${i} DONE"
done
echo "[INFO] END COMPUTING DATA"

## GATHER ALL DATA IN ONE FILE
echo "----------------------------"
echo "[INFO] START FORMATING DATA"
python3 ./scripts/2_format_data.py "$pattern_path"
echo "[INFO] END FORMATING DATA"

## DISPLAY DATA
echo "----------------------------"
echo "[INFO] START DISPLAYING DATA"
data_file="${pattern_path}_final.txt"
python3 ./scripts/3_display_data.py "$data_file" "$schedule" "$nb_executions"
echo "[INFO] END DISPLAYING DATA"

# CLEANING
echo "----------------------------"
rm "$program"