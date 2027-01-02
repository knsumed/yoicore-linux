# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit desktop python-single-r1 xdg

DESCRIPTION="Welcome to yoiCore-linux: updates, programs, games, repair"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# Same source archive as app-admin/yoi (`make dist`, `make manifest`).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/welcome"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"
RESTRICT="mirror"

# Flathub's programs need sys-apps/flatpak, which comes with every desktop.
RDEPEND="
	${PYTHON_DEPS}
	$(python_gen_cond_dep '
		dev-python/pyqt6[gui,network,svg,widgets,${PYTHON_USEDEP}]
	')
	app-admin/yoi
	app-misc/yoicore-branding
	>=app-misc/yoicore-sets-0.1.0-r11
	gnome-extra/polkit-gnome
	sys-apps/pciutils
	sys-auth/polkit
"
BDEPEND="${PYTHON_DEPS}"

src_install() {
	python_doscript yoi-welcome
	exeinto /usr/libexec
	doexe yoi-welcome-helper
	python_fix_shebang "${ED}"/usr/libexec/yoi-welcome-helper
	insinto /usr/share/polkit-1/actions
	doins org.yoicore.welcome.policy
	domenu yoi-{welcome,flatpakref}.desktop
	insinto /etc/xdg/autostart
	newins yoi-welcome-autostart.desktop yoi-welcome.desktop
}
