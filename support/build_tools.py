"""Build the tool requirements of the dependency graph.

Some of them download binaries while they build, such as cmake from
ConanCenter, so it has to happen with the other downloads.
"""

import json
import os
import subprocess
import sys


def main(conan, directory, *profiles):
    with open(os.path.join(directory, "graph.json")) as f:
        nodes = json.load(f)["graph"]["nodes"].values()
    tools = sorted({node["ref"] for node in nodes
                    if node["context"] == "build"
                    and node["recipe"] != "Platform"})
    lockfile = os.path.join(directory, "conan.lock")
    for tool in tools:
        subprocess.run([conan, "install", f"--tool-requires={tool}",
                        *profiles, f"--lockfile={lockfile}",
                        "--lockfile-partial", "--build=missing",
                        f"--output-folder={directory}/tools"], check=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
