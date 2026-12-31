#!/usr/bin/env python3
"""Build a Buildroot SDK with Conan, use it to build the example application, run the
application with the QEMU user mode emulator of the SDK and check the result.

Run it on a Linux host:

    python3 build.py --buildroot <path to buildroot>
"""

import argparse
import shutil
import subprocess
import sys
from pathlib import Path

EXAMPLE = Path(__file__).resolve().parent
EXTERNAL = EXAMPLE.parent.parent


def run(command, **kwargs):
    """Run a command and stop on failure."""
    command = [str(c) for c in command]
    print("+", " ".join(command), flush=True)
    proc = subprocess.run(command, **kwargs)
    if proc.returncode:
        if proc.stdout:
            print(proc.stdout, end="")
        sys.exit(proc.returncode)
    return proc.stdout


def build_sdk(buildroot, output):
    """Build the SDK and extract it in <output>/sdk."""
    make = ["make", "-C", buildroot, f"O={output}", f"BR2_EXTERNAL={EXTERNAL}"]
    run(make + [f"BR2_DEFCONFIG={EXAMPLE / 'sdk_defconfig'}", "defconfig"])
    run(make + ["sdk"])

    tarball = max(output.glob("images/*_sdk-buildroot.tar.gz"), key=lambda p: p.stat().st_mtime)
    sdk = output / "sdk"
    shutil.rmtree(sdk, ignore_errors=True)
    sdk.mkdir()
    run(["tar", "xf", tarball, "-C", sdk, "--strip-components=1"])
    run([sdk / "relocate-sdk.sh"])
    return sdk


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--buildroot", required=True, type=Path, help="Buildroot source directory")
    parser.add_argument("--output", default="output-sdk-example", type=Path, help="Buildroot output directory")
    args = parser.parse_args()

    sdk = build_sdk(args.buildroot.resolve(), args.output.resolve())
    sysroot = next(sdk.glob("*/sysroot"))
    profiles = sdk / "share" / "conan" / "profiles"

    build = EXAMPLE / "build"
    shutil.rmtree(build, ignore_errors=True)
    run([sdk / "bin" / "conan", "install", ".", "-pr:h", profiles / "host", "-pr:b", profiles / "build",
         "--build=missing"], cwd=EXAMPLE)
    run(["cmake", "--preset", "conan-release"], cwd=EXAMPLE)
    run(["cmake", "--build", "--preset", "conan-release"], cwd=EXAMPLE)

    app = build / "Release" / "sdk_app"
    output = run([sdk / "bin" / "qemu-aarch64", "-L", sysroot, app], stdout=subprocess.PIPE, text=True)
    print(output, end="")

    if "sdk-app OK" not in output:
        sys.exit("The application did not run")
    print("OK: the application ran")


if __name__ == "__main__":
    main()
