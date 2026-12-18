# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI="8"

DESCRIPTION="Virtual for FORTRAN 77 BLAS implementation"
SLOT="0"
KEYWORDS="amd64"
IUSE="eselect-ldso flexiblas index64"
REQUIRED_USE="?? ( eselect-ldso flexiblas )"

RDEPEND="
	flexiblas? (
		sci-libs/flexiblas[system-blas(-),index64(-)?]
		sci-libs/blas-lapack-aux-wrapper[index64?]
	)
	!flexiblas? (
		>=sci-libs/lapack-3.8[eselect-ldso(-)?,-flexiblas(-),index64(-)?]
		eselect-ldso? (
			|| (
				>=sci-libs/lapack-3.8[eselect-ldso(-)]
				sci-libs/openblas[eselect-ldso(-)]
				sci-libs/blis[eselect-ldso(-)]
			)
		)
	)
"
