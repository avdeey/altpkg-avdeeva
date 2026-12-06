#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

int main(int argc, char **argv)
{
    const size_t buf_size = 4096;
    char buffer[4096];
    struct stat src_stat;
    struct stat dst_stat;
    int in_fd;
    int out_fd;
    int result = 0;

    if (argc != 3) {
        fprintf(stderr, "usage: %s SOURCE TARGET\n", argv[0]);
        return 2;
    }

    if (stat(argv[1], &src_stat) < 0) {
        perror("stat source");
        return 3;
    }
    if (stat(argv[2], &dst_stat) == 0) {
        if (src_stat.st_dev == dst_stat.st_dev && src_stat.st_ino == dst_stat.st_ino) {
            errno = EINVAL;
            perror("source and target are the same file");
            return 4;
        }
    } else if (errno != ENOENT) {
        perror("stat target");
        return 4;
    }

    in_fd = open(argv[1], O_RDONLY);
    if (in_fd < 0) {
        perror("open source");
        return 3;
    }

    out_fd = open(argv[2], O_WRONLY | O_CREAT | O_TRUNC, 0666);
    if (out_fd < 0) {
        perror("open target");
        if (close(in_fd) < 0)
            perror("close source");
        return 4;
    }

    for (;;) {
        ssize_t bytes_read = read(in_fd, buffer, buf_size);
        if (bytes_read < 0) {
            perror("read source");
            result = 5;
            break;
        }
        if (bytes_read == 0)
            break;

        ssize_t written = 0;
        while (written < bytes_read) {
            ssize_t n = write(out_fd, buffer + written, (size_t)(bytes_read - written));
            if (n < 0) {
                perror("write target");
                result = 6;
                break;
            }
            if (n == 0) {
                errno = EIO;
                perror("write target");
                result = 6;
                break;
            }
            written += n;
        }
        if (result != 0)
            break;
    }

    if (close(out_fd) < 0) {
        perror("close target");
        if (result == 0)
            result = 7;
    }
    if (close(in_fd) < 0) {
        perror("close source");
        if (result == 0)
            result = 7;
    }

    if (result != 0) {
        if (unlink(argv[2]) < 0 && errno != ENOENT)
            perror("unlink incomplete target");
        return result;
    }

    if (unlink(argv[1]) < 0) {
        perror("unlink source");
        return 8;
    }
    return 0;
}