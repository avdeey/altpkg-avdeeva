#define _POSIX_C_SOURCE 200809L
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdint.h>
static int add(char **out, size_t *len, size_t *cap, const char *s, size_t n) {
    if (n > SIZE_MAX - *len - 1) return -1;
    size_t need = *len + n + 1;
    if (need > *cap) {
        size_t nc = *cap ? *cap : 64;
        while (nc < need) { if (nc > SIZE_MAX / 2) { nc = need; break; } nc *= 2; }
        char *p = realloc(*out, nc);
        if (!p) return -1;
        *out = p; *cap = nc;
    }
    memcpy(*out + *len, s, n);
    *len += n; (*out)[*len] = '\0';
    return 0;
}
int main(int argc, char **argv) {
    if (argc != 4) { fprintf(stderr, "usage: %s REGEX REPLACEMENT STRING\n", argv[0]); return 2; }
    regex_t re;
    int err = regcomp(&re, argv[1], REG_EXTENDED);
    if (err) {
        char msg[256]; regerror(err, &re, msg, sizeof msg);
        fprintf(stderr, "%s\n", msg); return 2;
    }
    regmatch_t m[16];
    size_t nm = re.re_nsub + 1; if (nm > 16) nm = 16;
    int found = regexec(&re, argv[3], nm, m, 0) == 0;
    char *out = NULL; size_t len = 0, cap = 0;
    int bad = 0;
    if (!found) {
        bad = add(&out, &len, &cap, argv[3], strlen(argv[3])) != 0;
    } else {
        bad = add(&out, &len, &cap, argv[3], (size_t)m[0].rm_so) != 0;
        const char *r = argv[2];
        for (size_t i = 0; !bad && r[i]; ++i) {
            if (r[i] != '\\') { bad = add(&out, &len, &cap, r + i, 1) != 0; continue; }
            if (!r[i + 1]) { bad = add(&out, &len, &cap, "\\", 1) != 0; continue; }
            char next = r[++i];
            if (isdigit((unsigned char)next)) {
                size_t k = (size_t)(next - '0');
                if (k >= nm || m[k].rm_so < 0) {
                    fprintf(stderr, "replacement references missing group %zu\n", k);
                    free(out); regfree(&re); return 2;
                }
                bad = add(&out, &len, &cap, argv[3] + m[k].rm_so,
                          (size_t)(m[k].rm_eo - m[k].rm_so)) != 0;
            } else if (next == '\\') bad = add(&out, &len, &cap, "\\", 1) != 0;
            else bad = add(&out, &len, &cap, &next, 1) != 0;
        }
        if (!bad) bad = add(&out, &len, &cap, argv[3] + m[0].rm_eo,
                            strlen(argv[3] + m[0].rm_eo)) != 0;
    }
    regfree(&re);
    if (bad) { fprintf(stderr, "memory allocation failed\n"); free(out); return 2; }
    puts(out ? out : "");
    free(out);
    return 0;
}
