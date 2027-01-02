# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

USE_RUBY="ruby32 ruby33 ruby34 ruby40"

inherit ruby-ng-gnome2

DESCRIPTION="Ruby Glib2 bindings"
KEYWORDS="amd64"
RDEPEND=">=dev-libs/glib-2"
DEPEND=">=dev-libs/glib-2"

all_ruby_prepare() {
	ruby-ng-gnome2_all_ruby_prepare

	# As upstream's main branch: glib marks its flags with G_GNUC_FLAG_ENUM.
	sed -e 's/^\( *\)\\}\\s\*(\\w+)/\1\\}\\s*(?:G_GNUC_FLAG_ENUM\\s+)?(\\w+)/' -i lib/glib-mkenums.rb || die
	grep -q G_GNUC_FLAG_ENUM lib/glib-mkenums.rb || die

	# Skip spawn tests since our sandbox also provides items in the
	# environment and this makes the test fragile.
	rm -v test/test-spawn.rb || die
}
