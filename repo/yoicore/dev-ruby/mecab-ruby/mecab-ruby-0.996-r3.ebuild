# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

USE_RUBY="ruby32 ruby33 ruby34 ruby40"

inherit ruby-ng

DESCRIPTION="Ruby binding for MeCab"
HOMEPAGE="https://taku910.github.io/mecab/"
SRC_URI="https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/${PN%-*}/${P}.tar.gz"

LICENSE="|| ( BSD LGPL-2.1 GPL-2 )"
SLOT="0"
KEYWORDS="amd64"

DEPEND="~app-text/mecab-${PV}"
RDEPEND="${DEPEND}"

ruby_add_bdepend "virtual/rubygems"

DOCS=( AUTHORS README test.rb )
HTML_DOCS=( bindings.html )

all_ruby_prepare() {
	# C++17 has no register; extconf.rb does not read CXXFLAGS
	sed -i "s/\<register //" MeCab_wrap.cpp || die
}

each_ruby_configure() {
	${RUBY} extconf.rb || die
}

each_ruby_compile() {
	emake V=1
}

each_ruby_test() {
	# Not a real test but rather a sample program. But it works as a quick smoke test
	${RUBY} -I.:lib test.rb || die
}

each_ruby_install() {
	emake DESTDIR="${D}" install
}

all_ruby_install() {
	einstalldocs
}
