# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: pantheon.eclass
# @MAINTAINER:
# yoiCore maintainers
# @SUPPORTED_EAPIS: 8
# @BLURB: common parts of the elementary OS (Pantheon) components
# @DESCRIPTION:
# Every component is a Vala/Meson project hosted at github.com/elementary.

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

if [[ -z ${_PANTHEON_ECLASS} ]]; then
_PANTHEON_ECLASS=1

inherit gnome2-utils meson vala xdg

# @ECLASS_VARIABLE: PANTHEON_REPO
# @PRE_INHERIT
# @DESCRIPTION:
# Upstream repository name.
: "${PANTHEON_REPO:=${PN#pantheon-}}"

# @ECLASS_VARIABLE: PANTHEON_COMMIT
# @PRE_INHERIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# Commit to build for components whose GTK 4 version is not tagged yet.

HOMEPAGE="https://github.com/elementary/${PANTHEON_REPO}"
if [[ -n ${PANTHEON_COMMIT} ]]; then
	SRC_URI="https://github.com/elementary/${PANTHEON_REPO}/archive/${PANTHEON_COMMIT}.tar.gz"
else
	SRC_URI="https://github.com/elementary/${PANTHEON_REPO}/archive/refs/tags/${PV}.tar.gz"
fi
SRC_URI+=" -> ${P}.gh.tar.gz"
S="${WORKDIR}/${PANTHEON_REPO}-${PANTHEON_COMMIT:-${PV}}"

SLOT="0"

BDEPEND="
	$(vala_depend)
	dev-util/desktop-file-utils
	dev-util/glib-utils
	sys-devel/gettext
	virtual/pkgconfig
"

pantheon_src_prepare() {
	default
	vala_setup
}

pantheon_pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pantheon_pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}

fi

EXPORT_FUNCTIONS src_prepare pkg_postinst pkg_postrm
