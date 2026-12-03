# Claude instructions

Read and follow `AGENTS.md` before changing this repository. `README.md` is
the user-facing guide; keep it consistent with the code and this file.

This fork is a single headless `LinkDev.elf`, not an on-console app. Build it
with `make clean all` in Linux or WSL; the Makefile fetches a pinned SDK into
`.deps` unless `PS5_PAYLOAD_SDK` points to an installed one. Use
`make deploy PS5_HOST=192.0.2.10 PS5_PORT=9021` to send the ELF through elfldr.
The payload reports the base64 `PSN Account-ID`, eight-digit `Remote Play PIN`,
errors, and pairing result to both elfldr stdout and the PS5 kernel log.
Preserve both outputs and the five-minute pairing window when editing `main.c`.

For direct collection, send the ELF to elfldr on port 9021 and read its
stdout; for Payload Manager launches, read klogsrv on port 3232. See
`AGENTS.md` for exact commands, the source map, and verification steps. Use
placeholder IPs and synthetic codes in public material. Credit original
author John Törnblom and retain the GPL-3.0-or-later license.
