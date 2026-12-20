#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# yoi 2 against Portage itself (architecture C50): Portage's own gpkg code
# makes a package, yoi installs it into a scratch root, Portage's vartree
# must then see it, and yoi removes it again.
#
# Usage: PORTAGE_SRC=/path/to/portage yoi2/tests/portage-compat.sh
# Needs: a Portage source checkout, python3, zstd support in Portage,
# and yoi built (cargo build --release in yoi2/).
set -euo pipefail

: "${PORTAGE_SRC:?set PORTAGE_SRC to a Portage source checkout}"
here=$(cd "$(dirname "$0")/.." && pwd)
yoi=${YOI:-${here}/target/release/yoi}
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

mkdir -p "${work}/img/usr/bin" "${work}/host" "${work}/root"
printf 'hi\n' > "${work}/img/usr/bin/hello"
chmod 755 "${work}/img/usr/bin/hello"
pkg=${work}/host/app-misc__hello-1-1.gpkg.tar

PYTHONPATH=${PORTAGE_SRC}/lib python3 - "${work}/img" "${pkg}" <<'PYEOF' 2>/dev/null
import sys
import portage
from portage import gpkg
s = portage.config(clone=portage.settings)
s["BINPKG_COMPRESS"] = "zstd"
s.features.discard("binpkg-signing")
md = {"CATEGORY": b"app-misc\n", "PF": b"hello-1\n", "SLOT": b"0\n", "BUILD_ID": b"1\n"}
gpkg.gpkg(s, "hello-1", sys.argv[2]).compress(sys.argv[1], md)
PYEOF

printf 'ARCH: amd64\nREPO: yoicore\nVERSION: 0\n\nBUILD_ID: 1\nCPV: app-misc/hello-1\nPATH: %s\nSHA512: %s\nSIZE: %s\nSLOT: 0\n' \
	"$(basename "${pkg}")" "$(sha512sum "${pkg}" | cut -d' ' -f1)" "$(stat -c%s "${pkg}")" \
	> "${work}/host/Packages"

export YOI_BINHOST=file://${work}/host
y() { "${yoi}" --root "${work}/root" --yes "$@"; }
y refresh > /dev/null
y install hello > /dev/null
grep -qx hi "${work}/root/usr/bin/hello"

ROOT=${work}/root/ PYTHONPATH=${PORTAGE_SRC}/lib python3 - <<'PYEOF' 2>/dev/null
import os
import portage
vt = portage.db[os.environ["ROOT"]]["vartree"]
assert vt.dbapi.cpv_all() == ["app-misc/hello-1"], vt.dbapi.cpv_all()
assert vt.dbapi.aux_get("app-misc/hello-1", ["SLOT", "BUILD_ID"]) == ["0", "1"]
PYEOF

y remove hello > /dev/null
[[ ! -e ${work}/root/usr/bin/hello ]]
[[ -z $(ls -A "${work}/root/var/db/pkg/app-misc" 2>/dev/null) ]]
echo "portage-compat: PASS"
