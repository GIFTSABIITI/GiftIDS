# not a GNU package. You can remove this line, if
# have all needed files, that a GNU package needs
AUTOMAKE_OPTIONS = foreign 1.4
ACLOCAL_AMFLAGS = -I m4
EXTRA_DIST = ChangeLog COPYING LICENSE giftids.yaml.in \
             threshold.config SECURITY.md \
             $(GIFTIDS_UPDATE_DIR) \
	     lua \
	     acsite.m4 \
	     scripts/generate-images.sh \
	     scripts/docs-almalinux9-minimal-build.sh \
	     scripts/docs-ubuntu-debian-minimal-build.sh \
       scripts/evedoc.py \
	     examples/plugins
SUBDIRS = rust src plugins qa rules doc etc python ebpf \
          $(GIFTIDS_UPDATE_DIR)
DIST_SUBDIRS = $(SUBDIRS) examples/lib/simple examples/lib/custom \
		examples/lib/live

CLEANFILES = stamp-h[0-9]*

DISTCLEANFILES = compile_commands.json

install-data-am:
	@echo "Run 'make install-conf' if you want to install initial configuration files. Or 'make install-full' to install configuration and rules";

install-full:
	$(MAKE) install
	$(MAKE) install-conf
	$(MAKE) install-rules

install-conf:
	install -d "$(DESTDIR)$(e_sysconfdir)"
	@test -e "$(DESTDIR)$(e_sysconfdir)/giftids.yaml" || install -m 600 "$(top_srcdir)/giftids.yaml" "$(DESTDIR)$(e_sysconfdir)"
	@test -e "$(DESTDIR)$(e_sysconfdir)/classification.config" || install -m 600 "$(top_srcdir)/etc/classification.config" "$(DESTDIR)$(e_sysconfdir)"
	@test -e "$(DESTDIR)$(e_sysconfdir)/reference.config" || install -m 600 "$(top_srcdir)/etc/reference.config" "$(DESTDIR)$(e_sysconfdir)"
	@test -e "$(DESTDIR)$(e_sysconfdir)/threshold.config" || install -m 600 "$(top_srcdir)/threshold.config" "$(DESTDIR)$(e_sysconfdir)"
	install -d "$(DESTDIR)$(e_logfilesdir)"
	install -d "$(DESTDIR)$(e_logcertsdir)"
	install -d "$(DESTDIR)$(e_rundir)"
	install -m 770 -d "$(DESTDIR)$(e_localstatedir)"
	install -m 770 -d "$(DESTDIR)$(e_datadir)"
	install -m 770 -d "$(DESTDIR)$(e_sghcachedir)"

install-rules:
if INSTALL_GIFTIDS_UPDATE
	LD_LIBRARY_PATH=$(libdir) $(DESTDIR)$(bindir)/giftids-update \
		--giftids $(DESTDIR)$(bindir)/giftids \
		--giftids-conf $(DESTDIR)$(sysconfdir)/giftids/giftids.yaml \
		--no-test --no-reload
else
	@echo ""
	@echo "Warning: No rules will be downloaded as giftids-update"
	@echo "   is not available: ${install_giftids_update_reason}"
endif
	@echo ""
	@echo "You can now start giftids by running as root something like:"
	@echo "  $(DESTDIR)$(bindir)/giftids -c $(DESTDIR)$(e_sysconfdir)giftids.yaml -i eth0"
	@echo ""
	@echo "If a shared library is not found, you can add library paths with:"
	@echo "  LD_LIBRARY_PATH="$(DESTDIR)$(prefix)/lib" "$(DESTDIR)$(bindir)/giftids" -c "$(DESTDIR)$(e_sysconfdir)giftids.yaml" -i eth0"
	@echo ""
	@echo "The Emerging Threats Open rules are now installed. Rules can be"
	@echo "updated and managed with the giftids-update tool."
	@echo ""
	@echo "For more information please see:"
	@echo "  https://docs.giftids.io/en/latest/rule-management/index.html"
	@echo ""

install-library:
	cd src && $(MAKE) $@
	cd rust && $(MAKE) $@
	$(INSTALL) libgiftids-config "$(DESTDIR)$(bindir)/libgiftids-config"

install-headers:
	cd src && $(MAKE) $@

compile-commands:
if HAVE_CLANG
	$(MAKE) -C src clean
	TMP_DIR=$$(mktemp -d --suffix=.giftids-compile-commands) && \
	$(MAKE) EXTRA_CFLAGS="-MJ $$TMP_DIR/\$$*.json" && \
	echo '[' > $(top_builddir)/compile_commands.json && \
	cat $$TMP_DIR/*.json >> $(top_builddir)/compile_commands.json && \
	echo ']' >> $(top_builddir)/compile_commands.json && \
	rm -rf $$TMP_DIR
else
	@echo "clang compile_commands.json generation not supported with current compiler"
endif
