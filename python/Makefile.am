LIBS =	\
		giftids/__init__.py \
		giftids/config/__init__.py

EXTRA_DIST = $(LIBS) giftids/config/defaults.py

if HAVE_PYTHON

install-exec-local:
	install -d -m 0755 "$(DESTDIR)$(prefix)/lib/giftids/python/giftids/config"
	install -m 0644 giftids/config/defaults.py \
		"$(DESTDIR)$(prefix)/lib/giftids/python/giftids/config/defaults.py"

uninstall-local:
	rm -rf $(DESTDIR)$(prefix)/lib/giftids/python

clean-local:
	find . -name \*.pyc -print0 | xargs -0 rm -f

endif
