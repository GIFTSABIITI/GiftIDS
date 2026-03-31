LIBS =	\
	giftids/__init__.py \
	giftids/update/commands/__init__.py \
	giftids/update/commands/addsource.py \
	giftids/update/commands/checkversions.py \
	giftids/update/commands/disablesource.py \
	giftids/update/commands/enablesource.py \
	giftids/update/commands/listsources.py \
	giftids/update/commands/removesource.py \
	giftids/update/commands/updatesources.py \
	giftids/update/compat/__init__.py \
	giftids/update/compat/ordereddict.py \
	giftids/update/compat/argparse/__init__.py \
	giftids/update/compat/argparse/argparse.py \
	giftids/update/configs/__init__.py \
	giftids/update/config.py \
	giftids/update/data/__init__.py \
	giftids/update/data/index.py \
	giftids/update/data/update.py \
	giftids/update/__init__.py \
	giftids/update/engine.py \
	giftids/update/exceptions.py \
	giftids/update/extract.py \
	giftids/update/loghandler.py \
	giftids/update/main.py \
	giftids/update/maps.py \
	giftids/update/matchers.py \
	giftids/update/net.py \
	giftids/update/notes.py \
	giftids/update/osinfo.py \
	giftids/update/parsers.py \
	giftids/update/rule.py \
	giftids/update/sources.py \
	giftids/update/util.py \
	giftids/update/version.py

CONFIGS = \
	giftids/update/configs/disable.conf \
	giftids/update/configs/drop.conf \
	giftids/update/configs/enable.conf \
	giftids/update/configs/modify.conf \
	giftids/update/configs/threshold.in \
	giftids/update/configs/update.yaml

BINS =	giftids-update

if HAVE_PYTHON

install-exec-local:
	install -d -m 0755 "$(DESTDIR)$(prefix)/lib/giftids/python/giftids/update/commands"
	install -d -m 0755 "$(DESTDIR)$(prefix)/lib/giftids/python/giftids/update/compat/argparse"
	install -d -m 0755 "$(DESTDIR)$(prefix)/lib/giftids/python/giftids/update/configs"
	install -d -m 0755 "$(DESTDIR)$(prefix)/lib/giftids/python/giftids/update/data"
	for lib in $(LIBS); do \
		install $(srcdir)/$$lib "$(DESTDIR)$(prefix)/lib/giftids/python/$$lib"; \
	done
	for config in $(CONFIGS); do \
		install -m 0644 $(srcdir)/$$config "$(DESTDIR)$(prefix)/lib/giftids/python/$$config"; \
	done
	for bin in $(BINS); do \
		cat "$(srcdir)/bin/$$bin" | \
		    sed -e "1 s,.*,#"'!'" ${HAVE_PYTHON}," > "${DESTDIR}$(bindir)/$$bin"; \
		chmod 0755 "$(DESTDIR)$(bindir)/$$bin"; \
	done

uninstall-local:
	rm -f $(DESTDIR)$(bindir)/giftids-update
	rm -rf $(DESTDIR)$(prefix)/lib/giftids/python

clean-local:
	find . -name \*.pyc -print0 | xargs -0 rm -f

endif
