# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="allows using the IPP protocol, normally designed for network printers, to be used with USB printers as well"
HOMEPAGE="https://github.com/OpenPrinting/ipp-usb"

EGO_SUM=(
	"github.com/OpenPrinting/goipp v1.2.0"
	"github.com/OpenPrinting/goipp v1.2.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/OpenPrinting/ipp-usb/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	net-dns/avahi
	virtual/libusb:1
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/${PN} .
}

src_install() {
	dobin "${T}"/bin/*
	doman ipp-usb.8
	newinitd "${FILESDIR}"/ipp-usb.initd ipp-usb
	insinto /etc/ipp-usb
	doins ipp-usb.conf
	insinto /usr/share/ipp-usb/quirks
	doins ipp-usb-quirks/*.conf
	einstalldocs
}
