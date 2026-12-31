"""Conan deployer for Buildroot.

It splits the files of the host context packages of the graph:

- target/: executables and shared libraries, for the root filesystem
- staging/: headers and libraries, to build against
- licenses/ and packages.json: for legal-info

It also links generators/ to the folder of the files of the generators.
"""

import json
import os
import shutil


def _copy(source, destination, output, shared_only=False):
    """Copy a tree into another one, keeping symlinks."""
    for folder, dirs, files in os.walk(source):
        relative = os.path.relpath(folder, source)
        links = [d for d in dirs if os.path.islink(os.path.join(folder, d))]
        for name in files + links:
            if shared_only and ".so" not in name:
                continue
            origin = os.path.join(folder, name)
            target = os.path.normpath(
                os.path.join(destination, relative, name))
            os.makedirs(os.path.dirname(target), exist_ok=True)
            if os.path.lexists(target):
                output.warning(f"{target} is provided by two packages")
                os.remove(target)
            shutil.copy2(origin, target, follow_symlinks=False)


def _licenses(dep):
    license = dep.license
    if not license:
        return []
    return [license] if isinstance(license, str) else list(license)


def deploy(graph, output_folder, **kwargs):
    conanfile = graph.root.conanfile
    output = conanfile.output
    target = os.path.join(output_folder, "target", "usr")
    staging = os.path.join(output_folder, "staging", "usr")
    os.makedirs(target)
    os.makedirs(staging)
    os.symlink(conanfile.generators_folder,
               os.path.join(output_folder, "generators"))
    packages = []
    direct_programs = conanfile.conf.get(
        "user.buildroot_conan:direct_programs", default=True, check_type=bool)

    for require, dep in conanfile.dependencies.host.items():
        if dep.package_folder is None:
            continue
        cpp_info = dep.cpp_info.aggregated_components()
        # Programs of static dependencies are not needed at run time
        if require.run or (require.direct and direct_programs):
            for folder in cpp_info.bindirs:
                _copy(folder, os.path.join(target, "bin"), output)
        for folder in cpp_info.libdirs:
            _copy(folder, os.path.join(target, "lib"), output, True)
            _copy(folder, os.path.join(staging, "lib"), output)
        for folder in cpp_info.includedirs:
            _copy(folder, os.path.join(staging, "include"), output)

        name = f"{dep.ref.name}-{dep.ref.version}"
        license_folder = os.path.join(dep.package_folder, "licenses")
        files = []
        if os.path.isdir(license_folder):
            destination = os.path.join(output_folder, "licenses", name)
            _copy(license_folder, destination, output)
            files = sorted(
                os.path.relpath(os.path.join(folder, f), destination)
                for folder, _, found in os.walk(destination) for f in found)
        if not files:
            output.warning(f"{dep.ref}: no license files in the package")
        if not _licenses(dep):
            output.warning(f"{dep.ref}: the recipe declares no license")
        packages.append({"name": dep.ref.name,
                         "version": str(dep.ref.version),
                         "reference": dep.ref.repr_notime(),
                         "licenses": _licenses(dep),
                         "license_files": files,
                         "homepage": dep.homepage or ""})

    with open(os.path.join(output_folder, "packages.json"), "w") as f:
        json.dump(packages, f, indent=2)
