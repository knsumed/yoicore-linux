# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python bindings for the LangChain agent streaming protocol"
HOMEPAGE="https://github.com/langchain-ai/agent-protocol/tree/main/streaming"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/typing-extensions-4.13.0[${PYTHON_USEDEP}]
"
