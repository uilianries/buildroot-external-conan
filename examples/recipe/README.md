# Example: building an application as a Buildroot package

`hello-conan` (CMake) and `hello-autotools` (Autotools) are Buildroot packages whose dependencies come from Conan. The [guide](../../docs/recipe.md) explains how it works.

This folder is a second external tree, with the name `CONAN_EXAMPLE`. Pass it after the Conan tree.

## Run the example

You need a Linux host with the [Buildroot requirements](https://buildroot.org/downloads/manual/manual.html#requirement) and access to ConanCenter.

```
make -C buildroot-2026.11 O=$PWD/output-recipe-example \
    BR2_EXTERNAL=$PWD/buildroot-external-conan:$PWD/buildroot-external-conan/examples/recipe \
    BR2_DEFCONFIG=$PWD/buildroot-external-conan/examples/recipe/recipe_defconfig \
    defconfig
make -C output-recipe-example
```

The programs are `hello-conan` and `hello-autotools` in `output-recipe-example/target/usr/bin`.

## Files

- [package](package): the two Buildroot packages.
- [src](src): the CMake application and its `conanfile.txt`.
- [src-autotools](src-autotools): the Autotools application and its `conanfile.txt`.
- [recipe_defconfig](recipe_defconfig): Buildroot configuration.
