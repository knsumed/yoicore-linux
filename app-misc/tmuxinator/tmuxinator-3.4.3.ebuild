# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

USE_RUBY="ruby32 ruby33 ruby34 ruby40"

RUBY_FAKEGEM_EXTRADOC="CHANGELOG.md README.md"
RUBY_FAKEGEM_RECIPE_DOC="none"
RUBY_FAKEGEM_TASK_TEST=""
RUBY_FAKEGEM_GEMSPEC="tmuxinator.gemspec"

inherit bash-completion-r1 ruby-fakegem

DESCRIPTION="Create and manage tmux sessions from YAML files"
HOMEPAGE="https://github.com/tmuxinator/tmuxinator"
SRC_URI="
	https://github.com/tmuxinator/tmuxinator/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
"

ruby_add_rdepend "dev-ruby/erubi dev-ruby/thor"

all_ruby_prepare() {
	# works with later versions of thor too
	sed -e '/thor/s/~> 1.4.0/>= 1.4.0/' -i ${RUBY_FAKEGEM_GEMSPEC} || die
}

all_ruby_install() {
	all_fakegem_install
	newbashcomp completion/tmuxinator.bash tmuxinator
	insinto /usr/share/zsh/site-functions
	newins completion/tmuxinator.zsh _tmuxinator
}
