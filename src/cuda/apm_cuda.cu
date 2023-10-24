/**
 * APPROXIMATE PATTERN MATCHING
 *
 * INF560 X2016
 */
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/time.h>
#include <math.h>

#include "cuda_stuff.cuh"

#define APM_DEBUG 1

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

#define MIN3(a, b, c) ((a) < (b) ? ((a) < (c) ? (a) : (c)) : ((b) < (c) ? (b) : (c)))

int levenshtein(char *s1, char *s2, int len, int *column)
{
    unsigned int x, y, lastdiag, olddiag;

    for (y = 1; y <= len; y++)
    {
        column[y] = y;
    }
    for (x = 1; x <= len; x++)
    {
        column[0] = x;
        lastdiag = x - 1;
        for (y = 1; y <= len; y++)
        {
            olddiag = column[y];
            column[y] = MIN3(
                column[y] + 1,
                column[y - 1] + 1,
                lastdiag + (s1[y - 1] == s2[x - 1] ? 0 : 1));
            lastdiag = olddiag;
        }
    }
    return (column[len]);
}

__global__ void doLevenshtein(int pattern_size, int buf_size, char *devicePattern, char *deviceBuf, int *deviceResult)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;

    if (idx < buf_size - pattern_size)
    {
        printf("before malloc inside kernel function");
        int *column = (int *)malloc((pattern_size + 1) * sizeof(int));
        printf("after malloc inside kernel function");
        int distance = 0;

        // Calculate the Levenshtein distance
        unsigned int x, y, lastdiag, olddiag;

        for (y = 1; y <= pattern_size; y++)
        {
            column[y] = y;
        }

        for (x = 1; x <= pattern_size; x++)
        {
            column[0] = x;
            lastdiag = x - 1;

            for (y = 1; y <= pattern_size; y++)
            {
                olddiag = column[y];
                column[y] = min(min(column[y] + 1, column[y - 1] + 1), lastdiag + (devicePattern[y - 1] == deviceBuf[idx + x - 1] ? 0 : 1));
                lastdiag = olddiag;
            }
        }

        distance = column[pattern_size];
        deviceResult[idx] = distance;
        free(column);
    }
}

__global__ void cuda_hello()
{
    printf("Hello World du GPU\n");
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

    // CUDA SETUP
    int blockSize = 1024;
    int numBlocks = ceil(n_bytes / blockSize);

    // device variables
    char *deviceBuf;
    char *devicePattern;
    int *deviceResult;
    int *deviceBufSize;
    int *devicePatternSize;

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
        deviceBuf = NULL;
        cudaMalloc((void **)&deviceBuf, n_bytes * sizeof(char));
        cudaMemcpy(deviceBuf, buf, n_bytes * sizeof(char), cudaMemcpyHostToDevice);

        devicePattern = NULL;
        cudaMalloc((void **)&devicePattern, size_pattern * sizeof(char));
        cudaMemcpy(devicePattern, pattern[i], size_pattern * sizeof(char), cudaMemcpyHostToDevice);

        deviceResult = NULL;
        cudaMalloc((void **)&deviceResult, n_bytes * sizeof(int));
        cudaMemcpy(deviceResult, hostResult, n_bytes * sizeof(int), cudaMemcpyHostToDevice);

        cudaMalloc((void **)&deviceBufSize, sizeof(int));
        cudaMemcpy(deviceBufSize, &n_bytes, sizeof(int), cudaMemcpyHostToDevice);

        cudaMalloc((void **)&devicePatternSize, sizeof(int));
        cudaMemcpy(devicePatternSize, &size_pattern, sizeof(int), cudaMemcpyHostToDevice);

#if APM_DEBUG
        int total_memory_required = (sizeof(int) * (2 + n_bytes)) + (sizeof(char) * (n_bytes + size_pattern));
        double total_memory_gb = (double)total_memory_required / (1024 * 1024 * 1024);

        printf("Total memory required on GPU = %.2f GB\n", total_memory_gb);
#endif

        // cuda kernel
        // doLevenshtein<<<numBlocks, blockSize>>>(*devicePatternSize, *deviceBufSize, devicePattern, deviceBuf, deviceResult);
        cuda_hello<<<1, 1>>>();
        cudaError_t cudaerr = cudaDeviceSynchronize();
        if (cudaerr != cudaSuccess)
        {
            printf("kernel launch failed with error \"%s\".\n",
                   cudaGetErrorString(cudaerr));
        }

        // get results from device to host
        cudaMemcpy(hostResult, deviceResult, n_bytes * sizeof(int), cudaMemcpyDeviceToHost);

        // Free memory
        cudaFree(deviceBuf);
        cudaFree(devicePattern);
        cudaFree(deviceResult);
        cudaFree(deviceBufSize);
        cudaFree(devicePatternSize);

        // sum up results
        int sum = 0;
        for (int k = 0; k < n_bytes; k++)
        {
            sum += hostResult[k];
        }
        printf("Sum = %d\n", sum);
        n_matches[i] = sum;

#if APM_DEBUG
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

            int maxBlocks = maxBlocksX * maxBlocksY * maxBlocksZ;
            printf("  Max Number of Blocks in Grid: %d\n", maxBlocks);

            cudaDeviceSynchronize();
        }
#endif
        // CUDA STOP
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
