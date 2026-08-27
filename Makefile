PREFIX ?= $(HOME)/.local
BINDIR  = $(PREFIX)/bin
SERVICES= $(HOME)/Library/Services
SERVICE = Rip VIDEO_TS to MKV.workflow
VERSION = $(shell ./bin/videots2mkv --version | cut -d' ' -f2)

.PHONY: help install uninstall test check pkg clean lint

help:
	@echo "make install    install the command and the Finder service"
	@echo "make uninstall  remove both"
	@echo "make test       run the smoke tests"
	@echo "make check      verify dependencies"
	@echo "make lint       shell syntax check"
	@echo "make pkg        build dist/videots2mkv-$(VERSION).pkg"

install:
	@./install.sh

uninstall:
	@./uninstall.sh

test:
	@SUT=$(PWD)/bin/videots2mkv ./bin/videots2mkv-smoke

check:
	@./bin/videots2mkv --check

lint:
	@bash -n ./bin/videots2mkv && bash -n ./bin/videots2mkv-smoke && \
	 bash -n ./install.sh && bash -n ./uninstall.sh && echo "syntax OK"
	@plutil -lint "services/$(SERVICE)/Contents/Info.plist" \
	              "services/$(SERVICE)/Contents/document.wflow"

pkg:
	@./scripts/build-pkg.sh $(VERSION)

clean:
	@rm -rf build dist
