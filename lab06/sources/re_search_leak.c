#define _POSIX_C_SOURCE 200809L
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv) {
    int show = 0;
    const char *pattern;
    if (argc == 2) pattern = argv[1];
    else if (argc == 3 && strcmp(argv[1], "-m") == 0) { show = 1; pattern = argv[2]; }
    else { fprintf(stderr, "usage: %s [-m] REGEX\n", argv[0]); return 2; }
    regex_t re = {0};
    int err = regcomp(&re, pattern, REG_EXTENDED);
    if (err) {
        char msg[256]; regerror(err, &re, msg, sizeof msg);
        fprintf(stderr, "%s\n", msg); return 2;
    }
    char *line = NULL; size_t cap = 0; ssize_t n;
    regmatch_t m[16]; size_t nm = re.re_nsub + 1;
    if (nm > 16) nm = 16;
    while ((n = getline(&line, &cap, stdin)) != -1) {
        int had_nl = n > 0 && line[n - 1] == '\n';
        (void)strdup(line);
        if (had_nl) line[n - 1] = '\0';
        if (regexec(&re, line, nm, m, 0) == 0) {
            fputs(line, stdout); putchar('\n');
            if (show) for (size_t i = 0; i < nm; ++i)
                if (m[i].rm_so >= 0)
                    printf("group%zu=[%.*s] %ld:%ld\n", i,
                           (int)(m[i].rm_eo - m[i].rm_so),
                           line + m[i].rm_so, (long)m[i].rm_so,
                           (long)m[i].rm_eo);
        }
    }
    int failed = ferror(stdin);
    free(line); regfree(&re);
    return failed ? 1 : 0;
}
