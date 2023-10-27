/**
 * APPROXIMATE PATTERN MATCHING
 *
 * INF560 X2016
 */

#include <string.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/time.h>
#include <math.h>

#include "cuda_stuff.cuh"

#define APM_DEBUG 0

char *
read_input_file(char *filename, int *size)
{
    char *buf;
    off_t fsize;
    int fd = 0;
    int n_bytes = 1;

    /* Open the text file */
    fd = open(filename, O_RDONLY);
    if (fd == -1)
    {
        fprintf(stderr, "Unable to open the text file <%s>\n", filename);
        return NULL;
    }

    /* Get the number of characters in the textfile */
    fsize = lseek(fd, 0, SEEK_END);
    lseek(fd, 0, SEEK_SET);

#if APM_DEBUG
    printf("File length: %ld\n", fsize);
#endif

    /* Allocate data to copy the target text */
    buf = (char *)malloc(fsize * sizeof(char));
    if (buf == NULL)
    {
        fprintf(stderr, "Unable to allocate %ld byte(s) for main array\n",
                fsize);
        return NULL;
    }

    n_bytes = read(fd, buf, fsize);
    if (n_bytes != fsize)
    {
        fprintf(stderr,
                "Unable to copy %ld byte(s) from text file (%d byte(s) copied)\n",
                fsize, n_bytes);
        return NULL;
    }

#if APM_DEBUG
    printf("Number of read bytes: %d\n", n_bytes);
#endif

    *size = n_bytes;

    close(fd);

    return buf;
}

__global__ void doLevenshtein(int *pattern_size, int *buf_size, char *devicePattern, char *deviceBuf, int *deviceResult, int *deviceColumns)
{
    int buf_size_val = *buf_size;
    int pattern_size_val = *pattern_size;

    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx < buf_size_val - pattern_size_val)
    {
        int *column = deviceColumns + idx * buf_size_val;
        int distance = 0;

        // Calculate the Levenshtein distance
        unsigned int x, y, lastdiag, olddiag;

        for (y = 1; y <= pattern_size_val; y++)
        {
            column[y] = y;
        }

        for (x = 1; x <= pattern_size_val; x++)
        {
            column[0] = x;
            lastdiag = x - 1;
            for (y = 1; y <= pattern_size_val; y++)
            {
                olddiag = column[y];

                column[y] = column[y] + 1;
                if (column[y - 1] + 1 < column[y])
                {
                    column[y] = column[y - 1] + 1;
                }

                int sub_cost = 1;
                if (devicePattern[y - 1] == deviceBuf[idx + x - 1])
                {
                    sub_cost = 0;
                }

                if (lastdiag + sub_cost < column[y])
                {
                    column[y] = lastdiag + sub_cost;
                }
                lastdiag = olddiag;
            }
        }
        distance = column[pattern_size_val];
        deviceResult[idx] = distance;
    }
}

__global__ void incrementResults(int *deviceResult, int *pattern_size, int *buf_size)
{
    int pattern_size_val = *pattern_size;
    int buf_size_val = *buf_size;
    int calc = pattern_size_val + buf_size_val;
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    deviceResult[idx] = calc - calc + 1;
}

int main(int argc, char **argv)
{
    char **pattern;
    char *filename;
    int approx_factor = 0;
    int nb_patterns = 0;
    int i;
    char *buf;
    struct timeval t1, t2;
    double duration;
    int n_bytes;
    int *n_matches;

    /* Check number of arguments */
    if (argc < 4)
    {
        printf("Usage: %s approximation_factor "
               "dna_database pattern1 pattern2 ...\n",
               argv[0]);
        return 1;
    }

    /* Get the distance factor */
    approx_factor = atoi(argv[1]);

    /* Grab the filename containing the target text */
    filename = argv[2];

    /* Get the number of patterns that the user wants to search for */
    nb_patterns = argc - 3;

    /* Fill the pattern array */
    pattern = (char **)malloc(nb_patterns * sizeof(char *));
    if (pattern == NULL)
    {
        fprintf(stderr,
                "Unable to allocate array of pattern of size %d\n",
                nb_patterns);
        return 1;
    }

    /* Grab the patterns */
    for (i = 0; i < nb_patterns; i++)
    {
        int l;

        l = strlen(argv[i + 3]);
        if (l <= 0)
        {
            fprintf(stderr, "Error while parsing argument %d\n", i + 3);
            return 1;
        }

        pattern[i] = (char *)malloc((l + 1) * sizeof(char));
        if (pattern[i] == NULL)
        {
            fprintf(stderr, "Unable to allocate string of size %d\n", l);
            return 1;
        }

        strncpy(pattern[i], argv[i + 3], (l + 1));
    }

    printf("Approximate Pattern Mathing: "
           "looking for %d pattern(s) in file %s w/ distance of %d\n",
           nb_patterns, filename, approx_factor);

    buf = read_input_file(filename, &n_bytes);

    if (buf == NULL)
    {
        return 1;
    }

    /* Allocate the array of matches */
    n_matches = (int *)malloc(nb_patterns * sizeof(int));
    if (n_matches == NULL)
    {
        fprintf(stderr, "Error: unable to allocate memory for %ldB\n",
                nb_patterns * sizeof(int));
        return 1;
    }

    /*****
     * BEGIN MAIN LOOP
     ******/

    // device variables
    char *deviceBuf;
    char *devicePattern;
    int *deviceResult;
    int *deviceBufSize;
    int *devicePatternSize;
    int *deviceColumns;

    /* Timer start */
    gettimeofday(&t1, NULL);

    for (i = 0; i < nb_patterns; i++)
    {

        int size_pattern = strlen(pattern[i]);
        n_matches[i] = 0;

        /* Allocate the array of results */
        int *hostResult = NULL;
        hostResult = (int *)malloc(n_bytes * sizeof(int));
        memset(hostResult, 0, n_bytes * sizeof(int));

        // CUDA START

        // cuda allocs
        printf("cuda allocs\n");
        deviceBuf = NULL;
        gpuErrchk(cudaMalloc((void **)&deviceBuf, n_bytes * sizeof(char)));
        gpuErrchk(cudaMemcpy(deviceBuf, buf, n_bytes * sizeof(char), cudaMemcpyHostToDevice));

        devicePattern = NULL;
        gpuErrchk(cudaMalloc((void **)&devicePattern, size_pattern * sizeof(char)));
        gpuErrchk(cudaMemcpy(devicePattern, pattern[i], size_pattern * sizeof(char), cudaMemcpyHostToDevice));

        deviceResult = NULL;
        gpuErrchk(cudaMalloc((void **)&deviceResult, n_bytes * sizeof(int)));
        gpuErrchk(cudaMemcpy(deviceResult, hostResult, n_bytes * sizeof(int), cudaMemcpyHostToDevice));

        deviceBufSize = NULL;
        gpuErrchk(cudaMalloc((void **)&deviceBufSize, sizeof(int)));
        gpuErrchk(cudaMemcpy(deviceBufSize, &n_bytes, sizeof(int), cudaMemcpyHostToDevice));

        devicePatternSize = NULL;
        gpuErrchk(cudaMalloc((void **)&devicePatternSize, sizeof(int)));
        gpuErrchk(cudaMemcpy(devicePatternSize, &size_pattern, sizeof(int), cudaMemcpyHostToDevice));

        deviceColumns = NULL;
        gpuErrchk(cudaMalloc((void **)&deviceColumns, n_bytes * sizeof(char) * size_pattern));
        printf("cuda allocs done\n");

        // CUDA SETUP
        int blockSize = 1024;
        int numBlocks = ceil(n_bytes / blockSize) + 1;
        printf("size_pattern = %d, n_bytes = %d\n", size_pattern, n_bytes);

        // DEBUG
#if APM_DEBUG
        int total_memory_required = (sizeof(int) * (2 + (1 + size_pattern * sizeof(char)) * n_bytes)) + (sizeof(char) * (n_bytes + size_pattern));
        double total_memory_gb = (double)total_memory_required / (1024 * 1024 * 1024);
        printf("Total memory required on GPU = %.2f GB\n", total_memory_gb);

        printf("blockSize = %d, numBlocks = %d, total thread number = %d\n", blockSize, numBlocks, blockSize * numBlocks);

        int deviceCount;
        cudaGetDeviceCount(&deviceCount);

        if (deviceCount == 0)
        {
            fprintf(stderr, "No CUDA devices found.\n");
            return 1;
        }

        for (int device = 0; device < deviceCount; ++device)
        {
            cudaDeviceProp deviceProp;
            cudaGetDeviceProperties(&deviceProp, device);

            printf("Device %d: %s\n", device, deviceProp.name);
            printf("  Max Threads per Block: %d\n", deviceProp.maxThreadsPerBlock);
            printf("  Max Grid Dimensions: (%d, %d, %d)\n", deviceProp.maxGridSize[0], deviceProp.maxGridSize[1], deviceProp.maxGridSize[2]);

            int maxBlocksX = deviceProp.maxGridSize[0];
            int maxBlocksY = deviceProp.maxGridSize[1];
            int maxBlocksZ = deviceProp.maxGridSize[2];

            uint64_t maxBlocks = maxBlocksX * maxBlocksY * maxBlocksZ;
            printf("  Max Number of Blocks in Grid: %lu\n", maxBlocks);

            cudaDeviceSynchronize();
        }
#endif

        // cuda kernel

        printf("cuda before kernel launch\n");
        cudaGetLastError();
        doLevenshtein<<<numBlocks, blockSize>>>(devicePatternSize, deviceBufSize, devicePattern, deviceBuf, deviceResult, deviceColumns);
        // incrementResults<<<numBlocks, blockSize>>>(deviceResult, devicePatternSize, deviceBufSize);
        gpuErrchk(cudaPeekAtLastError());
        gpuErrchk(cudaDeviceSynchronize());

        printf("cuda after kernel synchronized\n");
        // get results from device to host
        cudaMemcpy(hostResult, deviceResult, n_bytes * sizeof(int), cudaMemcpyDeviceToHost);

        // Free memory
        gpuErrchk(cudaFree(deviceBuf));
        gpuErrchk(cudaFree(devicePattern));
        gpuErrchk(cudaFree(deviceResult));
        gpuErrchk(cudaFree(deviceBufSize));
        gpuErrchk(cudaFree(devicePatternSize));
        gpuErrchk(cudaFree(deviceColumns));

        // sum up results
        int sum = 0;
        for (int k = 0; k < n_bytes; k++)
        {
            sum += hostResult[k];
        }
        printf("Sum = %d\n", sum);
        n_matches[i] = sum;

        // CUDA ENDS
    }

    /* Timer stop */
    gettimeofday(&t2, NULL);

    duration = (t2.tv_sec - t1.tv_sec) + ((t2.tv_usec - t1.tv_usec) / 1e6);

    printf("APM done in %lf s\n", duration);

    /*****
     * END MAIN LOOP
     ******/

    for (i = 0; i < nb_patterns; i++)
    {
        printf("Number of matches for pattern <%s>: %d\n",
               pattern[i], n_matches[i]);
    }

    return 0;
}