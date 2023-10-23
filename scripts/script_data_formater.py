def generate_files_list(path, indice):
    files_list = []
    for number in range(1, indice+1):
        files_list.append(path + "_v" + str(number) + ".txt")
    return files_list

def generate_formated_data(files_list, output_file):
    with open(output_file, 'w') as output:
        output.write("apm_openmp\ntempseq 11.168466\nnbprocs time speedup\n")
        for file in files_list:
            with open(file) as f:
                f.readline()
                f.readline()
                f.readline()
                output.write(f.read())
            output.write("\n")

def start():
    path = "./Report/data/working_openmp_16_cores_guided"
    files_list = generate_files_list(path,5)
    output_file = path + "_final.txt"
    generate_formated_data(files_list,output_file)
    print("[SUCCESS] Données générées.")

start()