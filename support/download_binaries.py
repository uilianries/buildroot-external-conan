"""Download the binaries that the dependency graph takes from a remote."""

import json
import subprocess
import sys


def main(conan, graph_file):
    with open(graph_file) as f:
        nodes = json.load(f)["graph"]["nodes"]
    for node in nodes.values():
        if node["binary"] != "Download":
            continue
        reference = f"{node['ref']}:{node['package_id']}#{node['prev']}"
        subprocess.run([conan, "download", reference,
                        "-r", node["binary_remote"]], check=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
