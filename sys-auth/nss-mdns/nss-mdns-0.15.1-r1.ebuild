# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools multilib-minimal

DESCRIPTION="Name Service Switch module for Multicast DNS"
HOMEPAGE="https://github.com/lathiat/nss-mdns"
SRC_URI="https://github.com/lathiat/nss-mdns/releases/download/v${PV}/${P}.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"
IUSE="test"
RESTRICT="!test? ( test )"

RDEPEND=">=net-dns/avahi-0.6.31-r2[${MULTILIB_USEDEP}]"
DEPEND="${RDEPEND}
	test? ( >=dev-libs/check-0.11[${MULTILIB_USEDEP}] )"

PATCHES=(
	"${FILESDIR}"/lld-17-undefined-versioned-symbols.patch
)

src_prepare() {
	default
	# Only needed for LLD 17 patch
	eautoreconf
}

multilib_src_configure() {
	local myconf=(
		# $(localstatedir)/run/... is used to locate avahi-daemon socket
		--localstatedir=/var
		$(use_enable test tests)
	)

	ECONF_SOURCE=${S} \
	econf "${myconf[@]}"
}

multilib_src_install_all() {
	dodoc *.md

	insinto /etc
	doins "${FILESDIR}"/mdns.allow
}

pkg_postinst() {
	# yoiCore: printers and computers named NAME.local are found at once
	local conf=${EROOT}/etc/nsswitch.conf
	if [[ -f ${conf} ]] && ! grep -q '^hosts:.*mdns' "${conf}"; then
		sed -i '/^hosts:/s/\<dns\>/mdns4_minimal [NOTFOUND=return] dns/' "${conf}" || die
	fi
}

pkg_postrm() {
	if [[ -z ${REPLACED_BY_VERSION} && -f ${EROOT}/etc/nsswitch.conf ]]; then
		sed -i 's/ mdns4_minimal \[NOTFOUND=return\]//' "${EROOT}"/etc/nsswitch.conf || die
	fi
}
