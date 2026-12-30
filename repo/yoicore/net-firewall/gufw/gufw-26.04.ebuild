# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit desktop python-single-r1 xdg

DESCRIPTION="Set up the ufw firewall in a window"
HOMEPAGE="https://costales.github.io/projects/gufw/"
SRC_URI="https://github.com/costales/gufw/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

RDEPEND="
	${PYTHON_DEPS}
	net-firewall/ufw
	sys-apps/net-tools
	sys-auth/polkit
	x11-libs/gtk+:3[introspection]
	$(python_gen_cond_dep '
		dev-python/pygobject:3[${PYTHON_USEDEP}]
	')
"
BDEPEND="
	${PYTHON_DEPS}
	dev-util/intltool
	sys-devel/gettext
"

src_prepare() {
	default

	# With the Python that has the modules above
	sed -e "s|^python3|${EPYTHON}|" -e 's|\$1$|"$1"|' -i bin/gufw-pkexec || die
	sed -i "s|\$(which gufw-pkexec)|${EPREFIX}/usr/bin/gufw-pkexec|" bin/gufw || die
	grep -q "^${EPYTHON} " bin/gufw-pkexec || die
}

src_compile() {
	intltool-merge -d po gufw.desktop.in gufw.desktop || die

	local po
	for po in po/*.po; do
		msgfmt -o "${po%.po}.mo" "${po}" || die
	done
}

src_install() {
	dobin bin/gufw bin/gufw-pkexec
	domenu gufw.desktop
	doman man/gufw.8

	insinto /usr/share/gufw
	doins -r gufw data/media data/ui
	python_optimize "${ED}"/usr/share/gufw/gufw

	insinto /usr/share/icons/hicolor
	doins -r data/icons/.
	insinto /usr/share/polkit-1/actions
	doins policykit/actions/com.ubuntu.pkexec.gufw.policy
	insinto /usr/share/metainfo
	doins data/metainfo/io.github.costales.gufw.metainfo.xml
	insinto /etc/gufw
	doins -r data/app_profiles

	local mo lang
	for mo in po/*.mo; do
		lang=$(basename "${mo}" .mo)
		insinto /usr/share/locale/${lang}/LC_MESSAGES
		newins "${mo}" gufw.mo
	done
	einstalldocs
}
