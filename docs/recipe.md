# Build your app as a Buildroot package

## Problem and solution

**Problem:** your app must be built by Buildroot, and it declares its dependencies in a conanfile.

**Solution:** call `conan-dependencies` before the package infrastructure in its `.mk` file. Conan installs the dependencies before the app is configured.

## What you need

- A Buildroot configuration with this tree added (see [Adding the tree](../README.md#adding-the-tree)). When your package is in another external tree, pass this tree first in `BR2_EXTERNAL`.
- An app with a `conanfile.txt` or `conanfile.py` in its sources.
- Access to a Conan remote while Buildroot downloads.

## Steps

1. In the `.mk` file, set the Conan generators and call `conan-dependencies` before the package infrastructure:

   ```
   HELLO_CONAN_GENERATORS = CMakeDeps CMakeToolchain

   $(eval $(conan-dependencies))
   $(eval $(cmake-package))
   ```

2. In its `Config.in`, select the Conan profiles:

   ```
   select BR2_PACKAGE_HOST_CONAN_PROFILES
   ```

3. Build as usual:

   ```
   make
   ```

## Your app in your own external tree

Keep the package in an external tree. A package in Buildroot's own `package/` directory cannot use `conan-dependencies`: Buildroot reads it before this tree, so the call does nothing.

A minimal tree with the name `MYAPP`, for a C++ app built with CMake:

```
myapp/
├── external.desc
├── external.mk
├── Config.in
├── package/my-app/Config.in
├── package/my-app/my-app.mk
└── src/                      CMakeLists.txt, conanfile.txt and the sources
```

`external.desc`:

```
name: MYAPP
desc: My application
```

`external.mk`:

```
include $(sort $(wildcard $(BR2_EXTERNAL_MYAPP_PATH)/package/*/*.mk))
```

`Config.in`:

```
source "$BR2_EXTERNAL_MYAPP_PATH/package/my-app/Config.in"
```

`package/my-app/Config.in`:

```
config BR2_PACKAGE_MY_APP
	bool "my-app"
	depends on BR2_INSTALL_LIBSTDCPP
	select BR2_PACKAGE_HOST_CONAN_PROFILES
```

`package/my-app/my-app.mk`:

```
MY_APP_VERSION = 0.1.0
MY_APP_SITE = $(BR2_EXTERNAL_MYAPP_PATH)/src
MY_APP_SITE_METHOD = local
MY_APP_CONAN_GENERATORS = CMakeDeps CMakeToolchain

$(eval $(conan-dependencies))
$(eval $(cmake-package))
```

The `CMakeLists.txt` needs an `install()` rule, or the program does not reach the root filesystem.

Pass both trees, this one first, then enable `my-app` in **External options > My application**:

```
make -C <buildroot> O=<output> BR2_EXTERNAL=<path>/buildroot-external-conan:<path>/myapp menuconfig
make -C <output>
```

## After a change

| What changed | Command |
|---|---|
| Sources of a package with `<PKG>_SITE_METHOD = local` | `make <pkg>-rebuild all` |
| The conanfile, `<PKG>_CONAN_OPTS` or `<PKG>_CONAN_GENERATORS` | `make <pkg>-reconfigure all` |

Conan runs before the configure step, so `<pkg>-rebuild` does not run it again. With a `conan.lock` next to the conanfile, update the lockfile too when you change the requirements.

## Variables

| Variable | What it does |
|---|---|
| `<PKG>_CONAN_GENERATORS` | Conan generators, separated by spaces |
| `<PKG>_CONAN_OPTS` | More options for Conan, such as `-o "*:shared=True"` |
| `<PKG>_CONAN_DIR` | Set by the tree: where Conan writes the files of the generators |

## Build systems

| Build system | Generators | What the tree passes to the build |
|---|---|---|
| CMake (`cmake-package`) | `CMakeDeps CMakeToolchain` | The toolchain file of Conan, which chains the one of Buildroot |
| Autotools (`autotools-package`) | `AutotoolsDeps` | The flags and libraries of Conan, after those of Buildroot, on the `configure` line |
| Others (`generic-package` and more) | Your choice | Nothing. Your commands use the files in `$(<PKG>_CONAN_DIR)` |

## What happens

- **Before configure:** Conan downloads what the conanfile needs into `$(BR2_DL_DIR)/conan`, builds its tool requirements, and then installs without network access.
- **Tool requirements:** their programs, such as `flatc`, are in `PATH` while the app is configured, built and installed. With other build systems, your commands get it from `$(<PKG>_MAKE_ENV)`.
- **Install:** the app installs as usual. The shared libraries it needs go to `/usr/lib` of the root filesystem.

## Legal information

`make legal-info` adds the Conan packages of the app as in [Install Conan packages](deploy.md#legal-information).

## Limits

- `PkgConfigDeps` is not passed to the build. The `pkg-config` of Buildroot adds the sysroot to the paths of the `.pc` files, which breaks paths into the Conan cache.
- With Autotools, `<PKG>_CONF_ENV` of the package cannot set `CPPFLAGS`, `CFLAGS`, `CXXFLAGS`, `LDFLAGS` or `LIBS`, as the tree sets them.
- A `conan.lock` next to the conanfile is used to resolve the dependencies.
- `make source` fetches the Conan dependencies too, after extracting the sources of the package.
- Removing a requirement does not remove its files from the root filesystem. Build the image from clean.

## Example

[examples/recipe](../examples/recipe) builds two packages: `hello-conan` with CMake, which uses `fmt`, `flatbuffers`, `zlib` and the `flatc` compiler as a tool requirement, and `hello-autotools` with Autotools, which uses `zlib`.
