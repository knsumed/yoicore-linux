# GCC, for code that C23 (its default) refuses and whose build ignores CFLAGS.
source "${BASH_SOURCE[0]%/*}/gcc.bashrc"
export CC="${CC} -std=gnu17"
