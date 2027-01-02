# Old C++ code: `register`, narrowing, literals glued to a macro and `template` without arguments
# are accepted again, and <stdint.h> is there without being included.
export CXXFLAGS+=" -Wno-register -Wno-c++11-narrowing -Wno-error=reserved-user-defined-literal"
export CXXFLAGS+=" -Wno-error=missing-template-arg-list-after-template-kw -include stdint.h"
