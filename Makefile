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

ifdef PS5_PAYLOAD_SDK
    include $(PS5_PAYLOAD_SDK)/toolchain/prospero.mk
else
    $(error PS5_PAYLOAD_SDK is undefined)
endif

VERSION_TAG := $(shell git describe --abbrev=10 --dirty --always --tags)

CFLAGS := -O2 -g -Wall -Wextra -Werror -DVERSION_TAG=\"$(VERSION_TAG)\"
LDLIBS := -lSceRegMgr -lSceUserService -lSceRemoteplay

ELF := LinkDev.elf

.PHONY: all clean

all: $(ELF)

$(ELF): main.c regmgr.c regmgr.h
	$(CC) $(CFLAGS) -o $@ main.c regmgr.c $(LDLIBS)

clean:
	rm -f $(ELF)
