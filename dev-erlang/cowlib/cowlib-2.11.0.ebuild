# Copyright 1999-2021 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit rebar

DESCRIPTION="Support library for manipulating Web protocols"
HOMEPAGE="https://github.com/ninenines/cowlib"
SRC_URI="https://github.com/ninenines/${PN}/archive/${PV}.tar.gz
	-> ${P}.tar.gz"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"

DOCS=( README.asciidoc )

# TODO: cowlib has a test suite with lots of dependencies; enable it once those
# dependencies are merged as well
RESTRICT=test

# Override with EAPI default because it's missing cowlib.app.src and doesn't
# have any deps.
src_prepare() {
	# Erlang 27 and later refuse a type variable that is used once
	sed -i "s/parsed_event(), State} | {more, State}/parsed_event(), state()} | {more, state()}/" \
		src/cow_sse.erl || die
	default
}
