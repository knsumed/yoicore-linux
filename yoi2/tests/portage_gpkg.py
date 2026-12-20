# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Make a gpkg with Portage's own code, for yoi2/tests/portage-compat.sh.

Usage: python3 portage_gpkg.py IMAGE_DIR OUT.gpkg.tar [SIGNING_KEY]
With SIGNING_KEY, Portage signs the package (FEATURES=binpkg-signing) with
that key of the gpg home in $GNUPGHOME. With $GPKG_EBUILD, that file goes in
the metadata as hello-1.ebuild, and $GPKG_PHASES as DEFINED_PHASES.
"""

import os
import sys

import portage
from portage import gpkg


def main(argv):
    image, out = argv[1], argv[2]
    s = portage.config(clone=portage.settings)
    s["BINPKG_COMPRESS"] = "zstd"
    if len(argv) > 3:
        s.features.add("binpkg-signing")
        s["BINPKG_GPG_SIGNING_GPG_HOME"] = os.environ["GNUPGHOME"]
        s["BINPKG_GPG_SIGNING_KEY"] = argv[3]
        lock = os.path.join(os.environ["GNUPGHOME"], "sign.lock")
        s["BINPKG_GPG_SIGNING_BASE_COMMAND"] = (
            f"/usr/bin/flock {lock} /usr/bin/gpg --sign --armor [PORTAGE_CONFIG]")
    else:
        s.features.discard("binpkg-signing")
    md = {"CATEGORY": b"app-misc\n", "PF": b"hello-1\n", "SLOT": b"0\n", "BUILD_ID": b"1\n"}
    if os.environ.get("GPKG_EBUILD"):
        with open(os.environ["GPKG_EBUILD"], "rb") as f:
            md["hello-1.ebuild"] = f.read()
        md["EAPI"] = b"8\n"
        md["DEFINED_PHASES"] = os.environ.get("GPKG_PHASES", "").encode() + b"\n"
    gpkg.gpkg(s, "hello-1", out).compress(image, md)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
