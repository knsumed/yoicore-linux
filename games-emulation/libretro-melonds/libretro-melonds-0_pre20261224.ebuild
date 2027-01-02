# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

LIBRETRO_COMMIT_SHA="e67278ed388452bce6d41b54180d26065fd65e21"
LIBRETRO_REPO_NAME="libretro/melonDS"
KEYWORDS="amd64"
inherit libretro-core

DESCRIPTION="Nintendo DS core for RetroArch"
LICENSE="GPL-3+"
SLOT="0"

DEPEND="media-libs/libglvnd"
RDEPEND="${DEPEND}"
