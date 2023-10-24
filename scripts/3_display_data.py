import sys
import numpy as np
import seaborn as sns
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib as mpl

# VARIABLES
if len(sys.argv) > 1:
    data_file = sys.argv[1]
    nb_executions = sys.argv[2]
    scheduling = sys.argv[3]
    chunk_size = sys.argv[4]
else:
    print("Usage: script_display.py <data_file> <nb_executions> <scheduling> <chunk_size>")
    exit()

xlabel='Number of Cores'
ylabel='Speedup'
title=f'Speedup for {scheduling} scheduling with chunk size of {chunk_size}   [{nb_executions} executions]'

# READ DATA
with open(data_file) as f:
    program = f.readline().strip()
    temps_seq = f.readline().split()[1]
    df = pd.read_csv(f, header=0, names=['nbprocs', 'time', 'speedup'])

data = df.groupby(["nbprocs"],as_index=False).agg(
    min=pd.NamedAgg(column="speedup", aggfunc="min"),
    max=pd.NamedAgg(column="speedup", aggfunc="max"),
    mean=pd.NamedAgg(column="speedup", aggfunc="mean"))
data.reset_index(inplace=True)


ax = data.plot(x='nbprocs', y='mean', style='-', color='blue', label='Actual Speedup', marker='o')
data['nbprocs'].plot(ax=ax, style='--', color='r', label='Ideal Speedup')

ax.fill_between(x='nbprocs', y1='min', y2='max', data=data,
                color=mpl.colors.to_rgba('red', 0.15))
plt.xlabel(xlabel)
plt.ylabel(ylabel)
plt.title(title)
plt.grid(True)
plt.legend()
plt.show()
