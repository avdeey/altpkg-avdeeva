DOMAIN = inventory-lab09
LOCALE_DIR = $(CURDIR)/locale-b
POT = po/$(DOMAIN).pot
MO = $(LOCALE_DIR)/ru/LC_MESSAGES/$(DOMAIN).mo

all: inventory $(MO)

inventory: src/main.c
	$(CC) -Wall -Wextra -DTEXT_DOMAIN='"$(DOMAIN)"' -DLOCALE_DIR='"$(LOCALE_DIR)"' -o $@ $<

$(POT): src/main.c
	xgettext --from-code=UTF-8 -k_ -kngettext:1,2 -cTRANSLATORS: -o $@ $<

po/ru.po: $(POT)
	msgmerge --quiet --update --backup=none $@ $<
	touch $@

$(MO): po/ru.po
	mkdir -p $(@D)
	msgfmt --check --statistics -o $@ $<
