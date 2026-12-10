#include "config.h"

#include <errno.h>
#include <stdlib.h>
#include <libintl.h>
#include <locale.h>
#include <stdio.h>

#define _(message) gettext(message)

static void print_count(unsigned long count)
{
    /* TRANSLATORS: %lu is the number of items. */
    printf(ngettext("%lu item\n", "%lu items\n", count), count);
}

int main(int argc, char **argv)
{
    setlocale(LC_ALL, "");
    bindtextdomain(PACKAGE, LOCALEDIR);
    textdomain(PACKAGE);

#ifdef ENABLE_SUMMARY
    /* TRANSLATORS: Announced by the optional inspection mode. */
    puts(_("Inspection summary enabled."));
#endif

    /* TRANSLATORS: Greeting at the beginning of the inventory. */
    puts(_("Welcome to the revised inventory."));
    /* TRANSLATORS: Status of the items. */
    puts(_("Items are ready for inspection."));
    if (argc == 1) {
        for (unsigned long count = 1; count <= 3; ++count)
            print_count(count);
        return 0;
    }
    for (int i = 1; i < argc; ++i) {
        char *end;
        errno = 0;
        unsigned long count = strtoul(argv[i], &end, 10);
        if (errno || argv[i][0] < '0' || argv[i][0] > '9' || *end) {
            /* TRANSLATORS: %s is the invalid count supplied by the user. */
            fprintf(stderr, _("Invalid count: %s\n"), argv[i]);
            return 2;
        }
        print_count(count);
    }
    return 0;
}
