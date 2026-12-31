# Cross-compile with the SDK

## Problem and solution

**Problem:** your app declares its dependencies in a conanfile and you want to cross-compile it for a Buildroot device on your own machine, without learning Buildroot.

**Solution:** the SDK provides the toolchain, the device sysroot, the Conan client and the Conan profiles. You use the usual Conan and CMake commands.

## Who and where

| Step | Who | Where |
|---|---|---|
| Enable Conan in the SDK and build it | Image builder | Buildroot |
| Extract the SDK and build the app | App developer | Their own machine, outside Buildroot |

## What you need

- A Buildroot configuration with this tree added (see [Adding the tree](../README.md#adding-the-tree)).
- For C++ apps, a toolchain with C++ support: `BR2_TOOLCHAIN_BUILDROOT_CXX` for the internal toolchain, or `BR2_TOOLCHAIN_EXTERNAL_CXX` for a custom external one.
- An app with a conanfile (`conanfile.txt` or `conanfile.py`) and, for the commands below, the `CMakeDeps` and `CMakeToolchain` generators.
- On the app developer's machine: CMake 3.23 or newer, as the SDK does not include CMake by default, and access to a Conan remote with your dependencies.

## Steps

1. **Image builder:** enable `BR2_PACKAGE_HOST_CONAN_PROFILES` in **External options**. It also enables `BR2_PACKAGE_HOST_PYTHON_CONAN`.

2. **Image builder:** build the SDK:

   ```
   make sdk
   ```

   The tarball is `output/images/<BR2_SDK_PREFIX>.tar.gz`.

3. **App developer:** extract the SDK and run its relocation script once:

   ```
   tar xf <sdk>.tar.gz
   <sdk>/relocate-sdk.sh
   ```

4. **App developer:** build the project:

   ```
   <sdk>/bin/conan install . -pr:h <sdk>/share/conan/profiles/host -pr:b <sdk>/share/conan/profiles/build --build=missing
   cmake --preset conan-release
   cmake --build --preset conan-release
   ```

## Result

A binary for the device. With `cmake_layout` in the `[layout]` section of your conanfile, it is in `build/Release` (for `build_type=Release`). Without a layout, the build files and the binary are in your project folder.

## Example

[examples/sdk](../examples/sdk) builds the SDK, builds an app with it and runs the app with QEMU. The app uses Conan packages for the device and a Conan tool requirement built for your machine.

## What the SDK contains

### The two profiles

They are in `share/conan/profiles` of the SDK. Each profile finds the SDK from its own location when Conan loads it, so they need no environment script and work wherever the SDK is extracted.

- **Host profile** (`host`): your device.
  - `arch` comes from the target architecture of the configuration. For 32-bit ARM it also depends on the architecture level and the float ABI. Set `BR2_PACKAGE_HOST_CONAN_PROFILES_ARCH` when it cannot be derived, for example for big-endian ARM.
  - `compiler.version` is the major version of the GCC toolchain (`BR2_TOOLCHAIN_GCC_AT_LEAST`), internal or external.
  - `compiler.cppstd` and `build_type` come from `BR2_PACKAGE_HOST_CONAN_PROFILES_CPPSTD` (default `gnu17`) and `BR2_PACKAGE_HOST_CONAN_PROFILES_BUILD_TYPE` (default `Release`). Without C++ support in the toolchain, the C++ settings are left out.
  - In CMake projects, `build_type` does not select the optimization or debug flags. `toolchainfile.cmake` applies the flags of the Buildroot configuration and clears the CMake `Debug` flags, so `build_type=Debug` does not add `-g`. To change the flags, change the Buildroot configuration (`BR2_OPTIMIZE_*`, `BR2_ENABLE_DEBUG`) and build the SDK again.
  - The sysroot is the staging directory of the SDK, so CMake finds the libraries already in it with `find_package()`.
  - The compilers are the cross compilers of the SDK, also exported as `CC` and `CXX` for the build systems that read them.
  - Conan always treats the build as a cross-build and does not run the binaries it builds.
  - The Conan toolchain chains `share/buildroot/toolchainfile.cmake`, the CMake toolchain file of Buildroot.
- **Build profile** (`build`): the machine running the SDK.
  - Tools your build needs, such as code generators, are built to run there. The compiler is detected when Conan loads the profile.
  - The variables that the Buildroot `environment-setup` script exports for the target (`CC`, `CXX`, `CFLAGS`, `PKG_CONFIG` and others) are unset for these builds, in case you sourced it.
  - The package IDs of these tools include `user.buildroot_conan:context`, so they stay apart from packages for a device with the same architecture and compiler as your machine.

## Limits

- The SDK only runs on Linux, on the architecture it was built for.
- The host profile uses `compiler=gcc`, as Buildroot toolchains are GCC toolchains.
- The C library (glibc, musl, uClibc-ng) is not a Conan setting, so it is not part of the package ID.

## Troubleshooting

- **The build of `host-conan-profiles` stops with "no Conan arch".** Set `BR2_PACKAGE_HOST_CONAN_PROFILES_ARCH` to a value from Conan's `settings.yml`.
- **CMake does not find a library of the image.** It is not in the staging directory. Enable its Buildroot package and build the SDK again.
