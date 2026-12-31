# Install Conan packages into the root filesystem

## Problem and solution

**Problem:** a package is already in a Conan remote and you want it in your image, without writing a Buildroot package for it and for each of its dependencies.

**Solution:** require it in a conanfile. The `conan-packages` package of this tree installs it, with all its dependencies, into the root filesystem.

## What you need

- A Buildroot configuration with this tree added (see [Adding the tree](../README.md#adding-the-tree)).
- A conanfile (`conanfile.txt` or `conanfile.py`).
- Access to a Conan remote while Buildroot downloads.

## Steps

1. Write the conanfile:

   ```
   [requires]
   mosquitto/2.0.18

   [options]
   *:shared=True
   mosquitto/*:clients=True
   ```

   Options decide what a package contains. This recipe builds no programs unless you ask for them.

2. Enable **External options > conan-packages** and set the path of the conanfile (`BR2_PACKAGE_CONAN_PACKAGES_CONANFILE`).

3. Build as usual:

   ```
   make
   ```

## Options

| Option | What it does |
|---|---|
| `BR2_PACKAGE_CONAN_PACKAGES_CONANFILE` | Path of the conanfile. Required |
| `BR2_PACKAGE_CONAN_PACKAGES_LOCKFILE` | Conan lockfile, to use the same recipe revisions in every build |
| `BR2_PACKAGE_HOST_CONAN_PROFILES_REMOTE_URL` | Conan remote searched before ConanCenter, in the **conan-profiles** options. For authentication, set `CONAN_LOGIN_USERNAME` and `CONAN_PASSWORD` |

## What happens

- **Download** (`make source`): Conan resolves the dependency graph with the host and build profiles, and downloads recipes, sources and the available binaries into `$(BR2_DL_DIR)/conan`. It also builds the tool requirements, as some download while they build.
- **Build:** Conan builds the missing binaries without network access.
- **Install:** executables go to `/usr/bin` and shared libraries to `/usr/lib` of the root filesystem. Programs are taken from the packages you require directly and from those needed at run time. Headers and libraries go to the staging directory.

To keep the recipe revisions of a build, copy `output/build/conan-packages/conan/conan.lock` and set it as the lockfile.

## Legal information

`make legal-info` adds each Conan package to `output/legal-info`:

- a line in `manifest.csv`, as `conan:<name>`, with the license of the recipe,
- the files of the `licenses` folder of the package,
- an archive with its recipe and sources.

It builds `conan-packages` first, as the license files are in the packages. Check the warnings of the build: a recipe that does not declare a license or does not package its license files leaves a gap that you have to fill.

## Limits

- After changing the conanfile or a lockfile, run `make conan-packages-dirclean` and build again.
- Removing a requirement does not remove its files from the root filesystem. Build the image from clean.
- Other Buildroot packages may not find the libraries in the staging directory through `pkg-config` or CMake.
- A recipe that downloads in its `build()` method cannot be built without network access.

## Example

[examples/deploy](../examples/deploy) installs Mosquitto into a root filesystem.
