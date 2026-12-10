#include "config.h"
#include <ncurses.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
int main(void) {
    if (!isatty(STDIN_FILENO)) { fprintf(stderr, "keyscan: standard input is not a terminal\\n"); return 1; }
    initscr(); cbreak(); noecho();
    WINDOW *window = newwin(5, 40, 2, KEYSCAN_MARGIN); keypad(window, KEYSCAN_FUNCTION_KEYS); box(window, 0, 0);
    mvwprintw(window, 1, 2, "keyscan"); mvwprintw(window, 2, 2, "Press a key, q to quit"); wrefresh(window);
    int key;
    while ((key = wgetch(window)) != 'q') { werase(window); box(window, 0, 0); mvwprintw(window, 1, 2, "code: %d", key); mvwprintw(window, 2, 2, "name: %s", keyname(key)); wrefresh(window); }
    delwin(window); endwin(); return 0;
}