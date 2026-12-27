# Build the checked-in parser against a system ANTLR4 C++ runtime.
# Invoke from the repository root with make -f tools/sysy.mk.
ANTLR_INCLUDE ?= /usr/include/antlr4-runtime
ANTLR_LIB ?= -lantlr4-runtime

sources := $(sort $(wildcard src/*.cpp src/*/*.cpp src/*/*/*.cpp))
objects := $(patsubst src/%.cpp,build/obj/%.o,$(sources))

build/SysY: $(objects)
	$(CXX) $(LDFLAGS) $^ $(ANTLR_LIB) $(LDLIBS) -o $@

build/obj/%.o: src/%.cpp
	@mkdir -p $(@D)
	$(CXX) $(CPPFLAGS) -Isrc -isystem $(ANTLR_INCLUDE) $(CXXFLAGS) -std=c++17 -MMD -MP -c $< -o $@

.PHONY: check
check: build/SysY examples/add.sy
	./build/SysY -T -o build/add.tac examples/add.sy
	./build/SysY -S -o build/add.s examples/add.sy
	grep -Eq 'T[0-9]+ <- \(T[0-9]+ \+ T[0-9]+\)' build/add.tac
	grep -q 'CALL add' build/add.tac
	grep -Eq '^[[:space:]]+bl[[:space:]]+add[[:space:]]*$$' build/add.s

-include $(objects:.o=.d)
