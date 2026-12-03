# LinkDev (headless)

LinkDev pairs a local Remote Play client with an offline-activated, jailbroken
PS5. It has no on-console interface. When run through an ELF loader, it prints
the foreground user's base64 Account ID and an eight-digit pairing PIN to both
stdout and the PS5 kernel log. It also logs pairing success, rejection, or
expiry. No PSN connection is needed for local pairing.

## Prerequisites

- Activate the logged-in account with [OffAcct][offact], then reboot the PS5.
- Run [elfldr][elfldr] to receive payloads on TCP port 9021.
- Optionally run [klogsrv][klogsrv] to read the kernel log on TCP port 3232.

## Build

Install the [PS5 payload SDK][sdk] and build the single ELF:

```sh
PS5_PAYLOAD_SDK=/opt/ps5-payload-sdk make
```

The result is `LinkDev.elf`. Release builds attach this ELF directly.

## Pair with chiaki-ng

Start a kernel-log listener before launching if you want to see the messages
there. Replace the example IP with your PS5's address:

```sh
nc 192.0.2.10 3232
```

Send the ELF from a second terminal. The loader connection prints the Account
ID and PIN as soon as they are generated:

```sh
nc -q310 192.0.2.10 9021 < LinkDev.elf
```

You can also import `LinkDev.elf` into Payload Manager. When launched there,
watch klogsrv for the code; Payload Manager does not show the loader's stdout.

In chiaki-ng, register a PS5 by IP. Copy `PSN Account-ID` into its Account-ID
field and the eight digits from `Remote Play PIN` into its pairing PIN field.
Leave its optional Console PIN empty unless the PS5 account has a separate
login passcode. The pairing code expires after five minutes; run LinkDev again
for a fresh code if needed.

LinkDev enables the PS5 Remote Play setting if it was disabled. It pairs only
the currently foreground user. If pairing completes or is rejected, both
outputs report the result and the ELF exits. Avoid autoloading it at startup;
generate a code when you are ready to pair.

## Credits

The original [LinkDev][upstream] was created by John Törnblom. This fork builds
on his work and replaces the on-console interface with headless output for
direct ELF loading and kernel-log readers.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).

[offact]: https://github.com/ps5-payload-dev/offact
[elfldr]: https://github.com/ps5-payload-dev/elfldr
[klogsrv]: https://github.com/ps5-payload-dev/klogsrv
[sdk]: https://github.com/ps5-payload-dev/sdk
[upstream]: https://github.com/ps5-payload-dev/linkdev
