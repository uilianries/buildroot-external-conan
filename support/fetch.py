"""Fetch what "conan graph info" does not: the binaries that the dependency
graph takes from a remote, and those of the tool requirements.

Some tool requirements download binaries while they build, such as cmake from
ConanCenter, so they are built here, with the other downloads.
"""

import json
import os
import subprocess
import sys


def main(conan, directory, *profiles):
    with open(os.path.join(directory, "graph.json")) as f:
        nodes = json.load(f)["graph"]["nodes"].values()

    for node in nodes:
        if node["binary"] == "Download":
            reference = f"{node['ref']}:{node['package_id']}#{node['prev']}"
            subprocess.run([conan, "download", reference,
                            "-r", node["binary_remote"]], check=True)

    lockfile = os.path.join(directory, "conan.lock")
    tools = sorted({node["ref"] for node in nodes
                    if node["context"] == "build"
                    and node["recipe"] != "Platform"})
    for tool in tools:
        subprocess.run([conan, "install", f"--tool-requires={tool}",
                        *profiles, f"--lockfile={lockfile}",
                        "--lockfile-partial", "--build=missing",
                        f"--output-folder={directory}/tools"], check=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
