#define _XOPEN_SOURCE 700
#include <curses.h>
#include <locale.h>
#include <stdio.h>
#include <stdlib.h>
#include <wchar.h>

static void write_line(WINDOW *win, const char *line, int width)
{
    mbstate_t state = {0};
    int column = 0;

    while (*line && *line != '\n' && *line != '\r' && column < width) {
        if (*line == '\t') {
            int next = column + 8 - column % 8;
            while (column < next && column < width) {
                waddch(win, ' ');
                ++column;
            }
            ++line;
            continue;
        }

        wchar_t character;
        size_t size = mbrtowc(&character, line, MB_CUR_MAX, &state);
        if (size == (size_t)-1 || size == (size_t)-2) {
            state = (mbstate_t){0};
            waddch(win, '?');
            ++column;
            ++line;
            continue;
        }

        int cells = wcwidth(character);
        if (cells < 0) {
            waddch(win, '?');
            ++column;
        } else {
            if (column + cells > width)
                break;
            waddnstr(win, line, (int)size);
            column += cells;
        }
        line += size;
    }
}

static int show_file(const char *name, char **lines, size_t count)
{
    if (initscr() == NULL)
        return 1;

    noecho();
    cbreak();
    int rows;
    int cols;
    getmaxyx(stdscr, rows, cols);
    WINDOW *body = rows > 1 ? newwin(rows - 1, cols, 1, 0) : NULL;
    if (body == NULL) {
        endwin();
        fprintf(stderr, "Show: terminal window is too small\n");
        return 1;
    }

    keypad(body, TRUE);
    write_line(stdscr, name, cols);
    refresh();

    size_t first = 0;
    size_t page = (size_t)(rows - 1);
    int key;
    do {
        werase(body);
        for (size_t i = 0; i < page && i < count - first; ++i) {
            wmove(body, (int)i, 0);
            write_line(body, lines[first + i], cols);
        }
        wrefresh(body);
        key = wgetch(body);
        if (key == ' ' && count - first > page)
            first += page;
    } while (key != 'q' && key != ERR);

    delwin(body);
    endwin();
    return key == ERR ? 1 : 0;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s FILE\n", argv[0]);
        return 1;
    }

    FILE *file = fopen(argv[1], "r");
    if (file == NULL) {
        perror(argv[1]);
        return 1;
    }

    char **lines = NULL;
    size_t count = 0;
    size_t capacity = 0;
    char *line = NULL;
    size_t line_capacity = 0;
    int status = 1;

    while (getline(&line, &line_capacity, file) >= 0) {
        if (count == capacity) {
            size_t next = capacity ? capacity * 2 : 32;
            char **more = realloc(lines, next * sizeof(*lines));
            if (more == NULL) {
                perror("realloc");
                goto cleanup;
            }
            lines = more;
            capacity = next;
        }
        lines[count++] = line;
        line = NULL;
        line_capacity = 0;
    }

    if (feof(file)) {
        setlocale(LC_ALL, "");
        status = show_file(argv[1], lines, count);
    } else {
        perror(argv[1]);
    }

cleanup:
    free(line);
    for (size_t i = 0; i < count; ++i)
        free(lines[i]);
    free(lines);
    fclose(file);
    return status;
}
