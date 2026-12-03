/* Copyright (C) 2024 John Törnblom
 * Copyright (C) 2026 BlackBearRevived
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include <stdint.h>
#include <stdarg.h>
#include <stdio.h>
#include <time.h>
#include <unistd.h>

#include "regmgr.h"

extern int sceUserServiceGetForegroundUser(int *);
extern int sceUserServiceInitialize(void *);
extern int sceRemoteplayInitialize(void *, size_t);
extern int sceRemoteplayGeneratePinCode(uint32_t *);
extern int sceRemoteplayConfirmDeviceRegist(int *, int *);
extern int sceRemoteplayNotifyPinCodeError(int);
extern int sceKernelDebugOutText(int, const char *);

static void report(const char *fmt, ...)
{
    char message[256];
    char line[288];
    va_list args;

    va_start(args, fmt);
    vsnprintf(message, sizeof(message), fmt, args);
    va_end(args);
    snprintf(line, sizeof(line), "[LinkDev-headless] %s\n", message);
    fputs(line, stdout);
    fflush(stdout);
    sceKernelDebugOutText(0, line);
}

static void encode_account_id(uint64_t account_id, char output[13])
{
    static const char alphabet[] =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    const uint8_t *data = (const uint8_t *)&account_id;

    for (int i = 0, j = 0; i < 6; i += 3) {
        output[j++] = alphabet[data[i] >> 2];
        output[j++] = alphabet[((data[i] & 3) << 4) | (data[i + 1] >> 4)];
        output[j++] = alphabet[((data[i + 1] & 15) << 2) | (data[i + 2] >> 6)];
        output[j++] = alphabet[data[i + 2] & 63];
    }
    output[8] = alphabet[data[6] >> 2];
    output[9] = alphabet[((data[6] & 3) << 4) | (data[7] >> 4)];
    output[10] = alphabet[(data[7] & 15) << 2];
    output[11] = '=';
    output[12] = '\0';
}

static int current_account_id(char output[13])
{
    int user_id;
    int err = sceUserServiceGetForegroundUser(&user_id);
    if (err) {
        report("sceUserServiceGetForegroundUser failed: 0x%08x", (unsigned)err);
        return -1;
    }

    for (unsigned int i = 1; i <= 16; i++) {
        int candidate = 0;
        err = SCE_REGMGR_ENT_GET_n(i, USER_01_16_user_id, &candidate);
        if (err) {
            report("user slot %u lookup failed: 0x%08x", i, (unsigned)err);
            return -1;
        }
        if (candidate == user_id) {
            uint64_t account_id;
            err = SCE_REGMGR_ENT_GET_n(i, USER_01_16_account_id, &account_id);
            if (err) {
                report("account ID lookup failed: 0x%08x", (unsigned)err);
                return -1;
            }
            encode_account_id(account_id, output);
            return 0;
        }
    }

    report("No account ID for foreground user %d", user_id);
    return -1;
}

int main(void)
{
    char account_id[13];
    uint32_t pin = 0;
    int enabled = 0;
    int err;

    report("starting %s", VERSION_TAG);
    err = sceUserServiceInitialize(NULL);
    if (err) {
        report("sceUserServiceInitialize failed: 0x%08x", (unsigned)err);
        return 1;
    }
    err = sceRemoteplayInitialize(NULL, 0);
    if (err) report("sceRemoteplayInitialize returned 0x%08x", (unsigned)err);

    err = SCE_REGMGR_ENT_GET(REMOTEPLAY_rp_enable, &enabled);
    if (err) {
        report("Remote Play setting lookup failed: 0x%08x", (unsigned)err);
        return 1;
    }
    if (enabled != 1) {
        enabled = 1;
        err = SCE_REGMGR_ENT_SET(REMOTEPLAY_rp_enable, &enabled);
        if (err) {
            report("Remote Play enable failed: 0x%08x", (unsigned)err);
            return 1;
        }
    }
    if (current_account_id(account_id)) return 1;

    sceRemoteplayNotifyPinCodeError(1);
    err = sceRemoteplayGeneratePinCode(&pin);
    if (err) {
        report("PIN generation failed: 0x%08x", (unsigned)err);
        return 1;
    }

    report("PSN Account-ID: %s", account_id);
    report("Remote Play PIN: %08u", pin);
    report("Pair in chiaki-ng within five minutes");

    time_t deadline = time(NULL) + 300;
    while (time(NULL) < deadline) {
        int status = 0;
        int pair_error = 0;
        err = sceRemoteplayConfirmDeviceRegist(&status, &pair_error);
        if (err) {
            report("Pairing status failed: 0x%08x", (unsigned)err);
            return 1;
        }
        if (status == 2) {
            report("Pairing complete");
            return 0;
        }
        if (status == 3) {
            report("Pairing rejected: 0x%08x", (unsigned)pair_error);
            return 1;
        }
        sleep(1);
    }

    report("Pairing code expired; run the ELF again for a new code");
    return 2;
}
