# Agent guide

This repository builds one headless PS5 Remote Play pairing payload. Read
`README.md` for the user workflow. The original LinkDev was created by John
Törnblom; preserve that credit and the GPL-3.0-or-later license.

## Repository map

- `main.c` contains the payload. It initializes user and Remote Play services,
  enables Remote Play if needed, finds the foreground user's account ID in
  RegMgr, generates a PIN, and polls pairing status for up to five minutes.
- `report()` in `main.c` sends each message to both flushed stdout and
  `sceKernelDebugOutText`. Keep both paths when changing user-visible output.
- `regmgr.c` and `regmgr.h` provide the RegMgr entry accessors and constants.
  The account ID is an eight-byte value encoded as 12-character base64 for
  Remote Play clients. Preserve the byte order when changing this code.
- `Makefile` downloads a pinned PS5 payload SDK into ignored `.deps` when
  `PS5_PAYLOAD_SDK` is unset, builds `LinkDev.elf`, and offers `make deploy`.
  The payload has no SDL or on-console UI dependency.
  `.github/workflows/ci.yml` builds the same ELF and uploads it as the
  `LinkDev` artifact.

## Build and check

Use a Linux shell; on Windows, WSL is suitable. Install the host tools listed
in `README.md`, then run:

```sh
make clean all
file LinkDev.elf
```

`make deps` fetches the SDK without building. Set `PS5_PAYLOAD_SDK` to use an
existing SDK. `LinkDev.elf` and `.deps` are ignored by Git. After source
changes, check the build and `git diff --check`. Run Git commands from WSL
when working in a Windows checkout. CI is the final build check for a pushed
change.

## Run and collect pairing values

The PS5 needs an offline-activated foreground account (for example, OffAcct),
a reboot after activation, and elfldr listening on TCP port 9021. Replace the
example address below with the console's actual IP address. To read the kernel
log, start klogsrv on the PS5 and connect to its TCP port 3232 first:

```sh
nc 192.0.2.10 3232
```

From a second terminal, send the ELF to elfldr and keep the connection open
long enough to receive the payload's stdout:

```sh
nc -N 192.0.2.10 9021 < LinkDev.elf
```

Or build and send in one command with
`make deploy PS5_HOST=192.0.2.10 PS5_PORT=9021`. Both variables are required.

Read the `PSN Account-ID:` and `Remote Play PIN:` lines prefixed with
`[LinkDev-headless]`. The Account ID is base64; the PIN is exactly eight
digits, including any leading zeroes. Enter these in chiaki-ng's Account-ID
and pairing PIN fields while registering the PS5 by IP. The optional Console
PIN is a separate PS5 login passcode. The pairing PIN expires after five
minutes; launch the ELF again to obtain a fresh one. A successful registration
prints `Pairing complete`.

Payload Manager can launch the ELF, but it does not expose elfldr stdout.
Collect values from klogsrv in that case. Nothing opens on the PS5 screen.

## Development boundaries

- Keep the payload headless unless the user explicitly asks for an interface.
- Preserve both stdout and kernel-log reporting for codes, errors, and pairing
  result. Keep the PIN's zero-padded eight-digit format.
- Do not put real Account IDs, PINs, console addresses, or captured kernel
  logs into commits, tests, documentation, issues, or CI output. Use examples
  such as `192.0.2.10` and synthetic values.
- Do not deploy a rebuilt ELF to a console unless that is part of the task;
  building and checking it locally is enough for documentation edits.
