# buildroot-external-conan

![Buildroot External Conan](logo.png)

A [Buildroot](https://buildroot.org) external tree (br2-external) that brings the [Conan](https://conan.io) C/C++ package manager to Buildroot.

## Which way do you need?

### Cross-compile your app with the SDK

**Problem:** your app declares its dependencies in a conanfile and you want to cross-compile it for the device on your own machine, without learning Buildroot.

**Solution:** the image builder adds Conan and two Conan profiles to the Buildroot SDK. You build with the usual Conan and CMake commands, outside Buildroot.

```
# app developer, in the extracted SDK
<sdk>/bin/conan install . \
    -pr:h <sdk>/share/conan/profiles/host \
    -pr:b <sdk>/share/conan/profiles/build \
    --build=missing
```

Guide: [Cross-compile with the SDK](docs/sdk.md). Runnable example: [examples/sdk](examples/sdk).

### Install Conan packages into the root filesystem

**Problem:** a package is already in a Conan remote and you want it in your image.

**Solution:** require it in a conanfile. The `conan-packages` package installs it and its dependencies.

Guide: [Install Conan packages into the root filesystem](docs/deploy.md). Example: [examples/deploy](examples/deploy).

### Build your app as a Buildroot package

**Problem:** your app must be built by Buildroot, with dependencies from its conanfile.

**Solution:** add `$(eval $(conan-dependencies))` before the package line of its `.mk` file, such as `cmake-package` or `autotools-package`.

Guide: [Build your app as a Buildroot package](docs/recipe.md). Example: [examples/recipe](examples/recipe).

### Host and build profiles

Conan uses two profiles:

- **Host profile**: describes the device you are building for.
- **Build profile**: describes the machine that runs the build, which is where build tools such as code generators run.

## Supported releases

| Buildroot | Conan |
|---|---|
| 2026.11 | 2.36.0 |

Only Conan 2 is supported. Buildroot toolchains are GCC toolchains, internal or external.

## Adding the tree

Pass the path of this repository in `BR2_EXTERNAL` when you configure Buildroot. Buildroot saves it, so you only pass it once per output directory:

```
make -C <buildroot> O=<output> BR2_EXTERNAL=<path>/buildroot-external-conan menuconfig
```

The options are in **External options**. The name of the tree is `CONAN`, so its path is in `BR2_EXTERNAL_CONAN_PATH`.

When the output directory was already built without Conan, its host Python has no `sqlite3` module. Rebuild it once after enabling Conan:

```
make -C <output> host-python3-dirclean
make -C <output>
```

## What the tree adds

| Package | Option | What it does |
|---|---|---|
| `host-python-conan` | `BR2_PACKAGE_HOST_PYTHON_CONAN` | The `conan` command in the host directory |
| `host-conan-profiles` | `BR2_PACKAGE_HOST_CONAN_PROFILES` | Host and build profiles in `share/conan/profiles` of the host directory |
| `conan-dependencies` | (infrastructure) | A package whose dependencies come from Conan |
| `conan-packages` | `BR2_PACKAGE_CONAN_PACKAGES` | Installs the packages of a conanfile into the root filesystem |
| `host-python-fasteners` | (dependency) | Not in Buildroot |
| `host-python-colorama`, `host-python-distro` | (dependency) | Host variants of Buildroot packages that only have a target variant |

Enabling Conan also builds the host Python with its `sqlite3` module, which Buildroot leaves out and Conan needs for its cache.

## Known gaps

- The host variants of `python-colorama` and `python-distro` and the `sqlite3` change of the host Python belong in Buildroot itself. They are here until they are accepted upstream.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
