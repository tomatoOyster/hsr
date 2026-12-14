# hsr - a tiny ASCII high-speed train for the terminal.
#
#   make            build ./hsr (hsr.exe on Windows)
#   make install    install to $(PREFIX)/bin (PREFIX defaults to /usr/local;
#                   on Termux the environment's PREFIX is used automatically)
#   make uninstall  remove the installed binary
#   make clean      remove the build artifact

ifeq ($(OS),Windows_NT)
CXX ?= g++
else
CXX ?= $(shell command -v c++ 2>/dev/null || command -v clang++ 2>/dev/null || echo c++)
endif
CXXFLAGS ?= -O2 -std=c++11 -Wall -Wextra -pedantic
LDFLAGS ?=

PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
DESTDIR ?=

ifeq ($(OS),Windows_NT)
EXEEXT := .exe
RM := cmd /C del /Q
THREAD_FLAGS :=
else
EXEEXT :=
RM := rm -f
THREAD_FLAGS := -pthread
endif

TARGET := hsr$(EXEEXT)

.PHONY: all clean install uninstall

all: $(TARGET)

$(TARGET): hsr.cpp
	$(CXX) $(CXXFLAGS) $(THREAD_FLAGS) -o $@ hsr.cpp $(LDFLAGS)

clean:
	-$(RM) $(TARGET)

install: $(TARGET)
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 $(TARGET) "$(DESTDIR)$(BINDIR)/hsr$(EXEEXT)"

uninstall:
	-$(RM) "$(DESTDIR)$(BINDIR)/hsr$(EXEEXT)"
