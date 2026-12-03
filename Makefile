#   Copyright (C) 2024 John Törnblom
#
# This file is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; see the file COPYING. If not see
# <http://www.gnu.org/licenses/>.

.DEFAULT_GOAL := all

SDK_VERSION := v0.41.1
SDK_SHA256 := e811bc2e4676c5bb7f80a8fe928d2985dce599996a5ca6b54da3e72699287887
SDK_URL := https://github.com/ps5-payload-dev/pacbrew-repo/releases/download/$(SDK_VERSION)/ps5-payload-dev.tar.gz
SDK_ARCHIVE := $(CURDIR)/.deps/ps5-payload-dev-$(SDK_VERSION).tar.gz
LOCAL_SDK := $(CURDIR)/.deps/ps5-payload-sdk-$(SDK_VERSION)
PS5_PAYLOAD_SDK ?= $(LOCAL_SDK)
SDK_MAKEFILE := $(PS5_PAYLOAD_SDK)/toolchain/prospero.mk
SDK_COMPILER := $(PS5_PAYLOAD_SDK)/bin/prospero-clang

ifeq ($(abspath $(PS5_PAYLOAD_SDK)),$(LOCAL_SDK))
SDK_READY := $(LOCAL_SDK)/.linkdev-ready

$(SDK_ARCHIVE):
	@mkdir -p "$(dir $@)"
	@set -eu; tmp="$@.tmp"; trap 'rm -f "$$tmp"' EXIT; \
		curl -fL --retry 3 -o "$$tmp" "$(SDK_URL)"; \
		printf '%s  %s\n' "$(SDK_SHA256)" "$$tmp" | sha256sum -c -; \
		mv "$$tmp" "$@"

$(SDK_READY): $(SDK_ARCHIVE)
	@set -eu; stage="$$(mktemp -d "$(CURDIR)/.deps/.sdk.XXXXXXXX")"; \
		trap 'rm -rf "$$stage"' EXIT; \
		tar -xzf "$(SDK_ARCHIVE)" -C "$$stage" --strip-components=1 opt/ps5-payload-sdk; \
		test -x "$$stage/ps5-payload-sdk/bin/prospero-clang"; \
		test -f "$$stage/ps5-payload-sdk/toolchain/prospero.mk"; \
		touch "$$stage/ps5-payload-sdk/.linkdev-ready"; \
		mv "$$stage/ps5-payload-sdk" "$(LOCAL_SDK)"
else
SDK_READY := $(SDK_MAKEFILE)

$(SDK_MAKEFILE):
	@echo "PS5 payload SDK not found at $(PS5_PAYLOAD_SDK)" >&2
	@exit 1
endif

VERSION_TAG := $(shell git describe --abbrev=10 --dirty --always --tags)

CFLAGS := -O2 -g -Wall -Wextra -Werror -DVERSION_TAG=\"$(VERSION_TAG)\"
LDLIBS := -lSceRegMgr -lSceUserService -lSceRemoteplay

ELF := LinkDev.elf

.PHONY: all clean deps check-deploy deploy

all: $(ELF)

deps: $(SDK_READY)

$(ELF): main.c regmgr.c regmgr.h $(SDK_READY)
	$(SDK_COMPILER) $(CFLAGS) -o $@ main.c regmgr.c $(LDLIBS)

check-deploy:
	@test -n "$(PS5_HOST)" || { echo 'Set PS5_HOST to the console IP address' >&2; exit 2; }
	@test -n "$(PS5_PORT)" || { echo 'Set PS5_PORT to the elfldr TCP port' >&2; exit 2; }
	@command -v nc >/dev/null || { echo 'Install netcat to use make deploy' >&2; exit 2; }

deploy: check-deploy $(ELF)
	@nc -N "$(PS5_HOST)" "$(PS5_PORT)" < "$(ELF)"

clean:
	rm -f $(ELF)
