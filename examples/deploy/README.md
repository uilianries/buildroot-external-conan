# Example: installing Conan packages into the root filesystem

The Mosquitto MQTT clients, from the `mosquitto/2.0.18` Conan package, in a Buildroot root filesystem. The [guide](../../docs/deploy.md) explains the steps.

## Run the example

You need a Linux host with the [Buildroot requirements](https://buildroot.org/downloads/manual/manual.html#requirement) and access to ConanCenter.

```
make -C buildroot-2026.11 O=$PWD/output-deploy-example \
    BR2_EXTERNAL=$PWD/buildroot-external-conan \
    BR2_DEFCONFIG=$PWD/buildroot-external-conan/examples/deploy/deploy_defconfig \
    defconfig
make -C output-deploy-example
```

The programs are in `output-deploy-example/target/usr/bin`, and the root filesystem in `output-deploy-example/images/rootfs.tar`.

## Files

- [deploy_defconfig](deploy_defconfig): Buildroot configuration.
- [conanfile.txt](conanfile.txt): the Conan package to install.
