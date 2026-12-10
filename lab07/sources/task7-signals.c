#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static int logfd = -1;
static volatile sig_atomic_t stop_count;

static void on_signal(int sig)
{
    const char *msg = sig == SIGUSR1 ? "received SIGUSR1\n" : "received SIGUSR2\n";
    (void)write(logfd, msg, strlen(msg));
    if (sig == SIGUSR2 && ++stop_count >= 2)
        _exit(77);
}

int main(int argc, char **argv)
{
    struct sigaction sa;
    char buf[32];
    int fd, i;
    ssize_t n;
    const char record[] = "sample record\n";
    (void)argc;
    (void)argv;
    memset(&sa, 0, sizeof sa);
    sa.sa_handler = on_signal;
    sigemptyset(&sa.sa_mask);
    if (sigaction(SIGUSR1, &sa, NULL) < 0 || sigaction(SIGUSR2, &sa, NULL) < 0) {
        perror("sigaction");
        return 3;
    }
    logfd = open("task7.log", O_WRONLY | O_CREAT | O_TRUNC, 0600);
    if (logfd < 0) { perror("open log"); return 4; }
    for (i = 0; i < 20; ++i) {
        fd = open("task7.data", O_RDWR | O_CREAT | O_TRUNC, 0600);
        if (fd < 0) { perror("open data"); return 5; }
        if (write(fd, record, sizeof record - 1) != (ssize_t)(sizeof record - 1)) { perror("write"); return 6; }
        if (lseek(fd, 0, SEEK_SET) < 0) { perror("lseek"); return 7; }
        n = read(fd, buf, sizeof buf);
        if (n < 0) { perror("read"); return 8; }
        if (write(logfd, buf, (size_t)n) != n) { perror("write log"); return 9; }
        if (close(fd) < 0) { perror("close data"); return 10; }
        (void)sleep(1);
    }
    if (close(logfd) < 0) { perror("close log"); return 11; }
    return 0;
}