# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Test package: fails to build unless CFLAGS target baseline x86-64"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

# Used by the yoi integration test I-3 (fallback ladder, architecture §5.3).
# The build fails when -march selects x86-64-v3 or higher, so that yoi has to
# fall back to "-march=x86-64".
src_compile() {
	local march
	march=$(grep -o -- '-march=[^ ]*' <<< "${CFLAGS}" | tail -n1)
	einfo "CFLAGS march: ${march:-none}"
	case ${march} in
		-march=x86-64-v3|-march=x86-64-v4|-march=native)
			die "fail-on-v3: refusing to build with ${march} (expected by the test)" ;;
	esac
	$(tc-getCC) ${CFLAGS} ${LDFLAGS} -o hello "${FILESDIR}"/hello.c || die
}

src_install() {
	dobin hello
}
