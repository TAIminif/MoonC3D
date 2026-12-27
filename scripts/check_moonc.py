"""Enforce the MoonBit toolchain baseline for the December acceptance run."""

import re
import subprocess


def main():
    version = subprocess.check_output(["moonc", "-v"], text=True).strip()
    match = re.search(r"\bv(\d+)\.(\d+)\.(\d+)(?:-([\w.-]+))?(?=\+|\s|$)", version)
    if match is None:
        raise SystemExit(f"Cannot determine moonc version: {version}")
    release = tuple(map(int, match.groups()[:3]))
    prerelease = match.group(4)
    rc = re.fullmatch(r"rc(\d+)", prerelease or "")
    if not (release > (1, 0, 0) or (
        release == (1, 0, 0)
        and (prerelease is None or (rc is not None and int(rc.group(1)) >= 3))
    )):
        raise SystemExit(f"MoonC3D requires moonc >= 1.0.0-rc3, found {version}")
    print(f"Compiler requirement satisfied: {version}")


if __name__ == "__main__":
    main()
