# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Desktop-wide service for actions offered by applications"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libgee:0.8=
	sys-apps/dbus
"
RDEPEND="${DEPEND}"
