"""Add the Conan packages of the image to Buildroot's legal-info.

For each package: its license files, an archive of its recipe and sources,
and a line in the manifest.
"""

import argparse
import csv
import json
import os
import shutil
import subprocess
import tarfile

# Folders of the Conan cache with what is needed to rebuild a package
FOLDERS = {"recipe": None,
           "export_source": "export_source",
           "source": "source"}


def cache_path(conan, reference, folder):
    """Path of a folder of a package, or None when it has no such folder."""
    command = [conan, "cache", "path", reference]
    if folder:
        command.append(f"--folder={folder}")
    result = subprocess.run(command, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.DEVNULL)
    if result.returncode:
        return None
    return result.stdout.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for option in ("conan", "packages", "licenses", "sources", "manifest"):
        parser.add_argument(f"--{option}", required=True)
    args = parser.parse_args()

    with open(args.packages) as f:
        packages = json.load(f)

    # Another package of the image may have listed a Conan package already
    listed = set()
    if os.path.exists(args.manifest):
        with open(args.manifest, newline="") as f:
            listed = {tuple(row[:2]) for row in csv.reader(f)}

    deployed = os.path.join(os.path.dirname(args.packages), "licenses")
    for package in packages:
        if (f"conan:{package['name']}", package["version"]) in listed:
            continue
        name = f"{package['name']}-{package['version']}"
        directory = f"conan-{name}"
        if package["license_files"]:
            shutil.copytree(os.path.join(deployed, name),
                            os.path.join(args.licenses, directory),
                            dirs_exist_ok=True)

        os.makedirs(os.path.join(args.sources, directory), exist_ok=True)
        archive = f"{name}.tar.gz"
        with tarfile.open(os.path.join(args.sources, directory, archive),
                          "w:gz") as tar:
            for label, folder in FOLDERS.items():
                path = cache_path(args.conan, package["reference"], folder)
                if path and os.path.isdir(path):
                    tar.add(path, arcname=f"{name}/{label}")
                elif label != "export_source":
                    print(f"WARNING: {package['reference']}: no {label}")

        with open(args.manifest, "a", newline="") as f:
            writer = csv.writer(f, quoting=csv.QUOTE_ALL, lineterminator="\n")
            writer.writerow([f"conan:{package['name']}",
                             package["version"],
                             ", ".join(package["licenses"]) or "unknown",
                             " ".join(package["license_files"]),
                             archive, package["homepage"], ""])


if __name__ == "__main__":
    main()
