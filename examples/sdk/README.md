# Example: building an application with Conan and the Buildroot SDK

A small C++ application cross-compiled with the Conan client and profiles shipped in the Buildroot SDK. It creates a FlatBuffers message, compresses and decompresses it with zlib and prints the result with fmt. The [guide](../../docs/sdk.md) explains the steps.

| Dependency | Comes from | Runs on |
|---|---|---|
| `fmt`, `flatbuffers`, `zlib` | Conan, built for the device | The device |
| `flatc` (FlatBuffers compiler) | Conan tool requirement, built for your machine | Your machine, at build time |

## Run the example

You need a Linux host with the [Buildroot requirements](https://buildroot.org/downloads/manual/manual.html#requirement), CMake 3.23 or newer and access to ConanCenter.

```
python3 buildroot-external-conan/examples/sdk/build.py --buildroot buildroot-2026.11
```

The Buildroot output goes to `output-sdk-example` in the current directory. Use `--output` to change it. The first run builds the toolchain, so it takes a while.

## What the script does

1. Configures Buildroot with [sdk_defconfig](sdk_defconfig) and this tree, builds the SDK and extracts it in the `sdk` folder of the output directory. It deletes an existing `sdk` folder first.
2. Builds the application with the SDK, in the `build` folder of the example, which it also deletes first.
3. Runs the application with the QEMU user mode emulator included in the SDK.
4. Checks that the application ran.

## Files

- [sdk_defconfig](sdk_defconfig): Buildroot configuration for the SDK.
- [build.py](build.py): builds the SDK, builds and runs the application with it and checks the result.
- [conanfile.txt](conanfile.txt): Conan dependencies and the CMake generators.
- [CMakeLists.txt](CMakeLists.txt): finds the dependencies, generates the FlatBuffers header with `flatc` and links the application.
- [monster.fbs](monster.fbs): FlatBuffers schema.
- [main.cpp](main.cpp): the application.
