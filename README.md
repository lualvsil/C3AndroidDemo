Experimental Android native application written in pure C3.

## Requirements

 - Android SDK (build-tools + platforms)
 - Android NDK r29+
 - C3 compiler (fork with Android fixes)

## C3 Compiler

This project currently requires a fork of C3 with Android-specific fixes:

- Fork: [C3 Android fixes](https://github.com/Book-reader/c3c)
- Branch: fix-termux

These fixes are required to support:
- Android NDK r29 sysroot layout
- linux-aarch64 host (Termux)

## Environment variables

```bash
export ANDROID_SDK_HOME=/path/to/android-sdk
export ANDROID_NDK=/path/to/android-ndk
```

## Build

Generate a debug keystore at android/debug.jks.
Then execute:
```bash
export KEYSTORE_PASS=your_password_here
make
```

## Host

Tested on:
- linux-aarch64 (Termux on Android)

## Notes

- This project currently uses a temporary linker workaround for NDK r29 layout changes.
- An extra `-L` path is added to the C3 linker invocation.
- This acknowledges the new sysroot layout used by recent NDK versions.
- A fork of C3 is currently required with Android-specific fixes.
