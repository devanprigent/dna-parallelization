import pandas as pd
import matplotlib.pyplot as plt

# VARIABLES
schedule = "dynamic"
data_file="./scripts/logs/data.txt"
xlabel='Number of Cores'
ylabel='Speedup'
title='DNA Comparison'

# READ DATA
with open(data_file) as f:
    program = f.readline().strip()
    temps_seq = f.readline().split()[1]
    data = pd.read_csv(f, header=0, names=['nbprocs', 'time', 'speedup'])

# DISPLAY DATA
fig, ax = plt.subplots(figsize=(10, 6))
plt.plot(data['nbprocs'], data['speedup'], marker='o',
         linestyle='-', color='b', label='Actual Speedup')
plt.plot(data['nbprocs'], data['nbprocs'],
         linestyle='--', color='r', label='Ideal Speedup')
plt.xlabel(xlabel)
plt.ylabel(ylabel)
plt.title(title)
plt.grid(True)
plt.legend()
plt.show()
