PREFIX ?= /usr/local
BINDIR = $(PREFIX)/bin
MANDIR = $(PREFIX)/share/man/man1
DOCDIR = $(PREFIX)/share/doc/build4

.PHONY: all install uninstall clean test

all:
	@echo "build4 - Docker-based cross-platform build tool"
	@echo "Run 'make install' to install"

install:
	@echo "Installing build4..."
	install -d $(BINDIR)
	install -m 755 build4 $(BINDIR)/
	install -d $(MANDIR)
	install -m 644 build4.1 $(MANDIR)/
	install -d $(DOCDIR)
	install -m 644 README.md $(DOCDIR)/
	@echo "build4 installed successfully"
	@echo "Run 'man build4' for documentation"

uninstall:
	@echo "Uninstalling build4..."
	rm -f $(BINDIR)/build4
	rm -f $(MANDIR)/build4.1
	rm -rf $(DOCDIR)
	@echo "build4 uninstalled"

clean:
	rm -rf build4/*/ demo/bin/ demo/*.o demo/hello_glib
	rm -rf test_workspace/ 2>/dev/null || true
	find . -name "*.o" -delete 2>/dev/null || true
	find . -name "*~" -delete 2>/dev/null || true

test:
	./test_build4.sh

test-single:
	@if [ -z "$(TESTNUM)" ]; then \
		echo "Usage: make test-single TESTNUM=<number>"; \
		exit 1; \
	fi
	./test_build4.sh -i $(TESTNUM)

.PHONY: debian-package
debian-package:
	dpkg-buildpackage -us -uc -b

