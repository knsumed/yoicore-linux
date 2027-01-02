# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Test package for yoi's fallback ladder: fails unless built for plain x86-64"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
# Never pulled by a set; masked in profiles/package.mask.  Used by test
# plan I-3 / roadmap J3.6: `yoi install yoicore-test/fail-on-v3` must fail at
# step 0 (profile flags, -march=x86-64-v2 or higher), then succeed at step 1
# (-march=x86-64) with package.env/yoi-fallback written.

src_compile() {
	local f
	for f in ${CFLAGS}; do
		case ${f} in
			-march=x86-64-v[2-4]|-march=native)
				die "fail-on-v3: built with ${f}; this test package needs -march=x86-64"
				;;
		esac
	done
	cat > hello.c <<-'EOC' || die
		#include <stdio.h>
		int main(void) { puts("fail-on-v3: built for plain x86-64"); return 0; }
	EOC
	${CC:-cc} ${CFLAGS} ${LDFLAGS} -o fail-on-v3 hello.c || die
}

src_install() {
	dobin fail-on-v3
}
