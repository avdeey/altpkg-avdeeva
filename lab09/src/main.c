#include <libintl.h>
#include <locale.h>
#include <stdio.h>

#define _(message) gettext(message)

int main(void)
{
    setlocale(LC_ALL, "");
    bindtextdomain(TEXT_DOMAIN, LOCALE_DIR);
    textdomain(TEXT_DOMAIN);

    /* TRANSLATORS: Greeting at the beginning of the inventory. */
    puts(_("Welcome to the inventory."));
    /* TRANSLATORS: The old manifest is no longer active. */
    puts(_("The old manifest is archived."));
    for (unsigned long count = 1; count <= 3; ++count) {
        /* TRANSLATORS: %lu is the number of items. */
        printf(_("Item count: %lu\n"), count);
    }
    return 0;
}
