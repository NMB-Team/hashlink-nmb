# Auto-generated from minta's Makefile template; do not edit

UNAME := $(shell uname)
CFLAGS = $(EXTRA_CFLAGS)
C23_FLAG := $(shell for flag in -std=c23 -std=c2x; do printf '%s\n' 'int main(void) { void *p = nullptr; return p != nullptr; }' | $(CC) $$flag -Werror -x c -fsyntax-only - >/dev/null 2>&1 && { echo $$flag; break; }; done)
ifeq ($(C23_FLAG),)
$(error HLC requires a C23 compiler with nullptr support ($(CC)))
endif
CPPFLAGS = ::if (jumboBuild != "true")::-DHL_MAKE ::end::-I$$makePath(::relDir::)
LDFLAGS = $(EXTRA_LDFLAGS)

ifdef DEBUG
CFLAGS += -g
else
CFLAGS += -O3
endif

override CFLAGS := $(filter-out -std=%,$(CFLAGS)) $(C23_FLAG)

ifdef MINTA
CPPFLAGS += -I$(MINTA)/include -I$(MINTA)/src
LDFLAGS += -L$(MINTA)/lib -L$(MINTA)
else
MINTA = /usr/local
endif

BAEL_DIR := $(firstword $(foreach dir,$(MINTA)/lib $(MINTA)/bin $(MINTA),$(if $(wildcard $(dir)/*.bael),$(dir))))
BAEL_FILES := $(if $(BAEL_DIR),$(wildcard $(BAEL_DIR)/*.bael))

ifeq ($(UNAME),Darwin)
LDLIBS = -lminta -lm::foreach libraries::::if (name == "uv"):: -luv::end:: $(MINTA)/lib/::name::.hdll::end::
LDFLAGS += -rpath $(MINTA)/lib
else
LDLIBS = -lminta -lm::foreach libraries::::if (name == "uv"):: -luv::end:: -l:::name::.hdll::end::
LDFLAGS += -Wl,-rpath $(MINTA)/lib
endif

ifeq ($(OS),Windows_NT)
LDFLAGS+=-municode
LDLIBS+=-ldbghelp
EXE_SUFFIX=.exe
endif
::if (jumboBuild == "true")::
::name::$(EXE_SUFFIX): ::name::.c | copy-bael
	$(CC) $(CPPFLAGS) $(CFLAGS) $^ -o $@ $(LDFLAGS) $(LDLIBS)
::else::
SRC_FILES=::foreach cfiles:: \
	::path::::end::

OBJ_FILES=$(patsubst %.c,%.o,$(SRC_FILES))

DEP_FILES=$(patsubst %.c,%.d,$(SRC_FILES))

RSP_FILE = objects.txt
$(shell rm -f $(RSP_FILE))
$(foreach o,$(OBJ_FILES),$(eval $(shell printf '%s\n' '$(o)' >> $(RSP_FILE))))

::name::$(EXE_SUFFIX): $(OBJ_FILES) | copy-bael
	$(CC) @$(RSP_FILE) -o $@ $(LDFLAGS) $(LDLIBS)

-include $(DEP_FILES)

%.o:
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) -MMD -MP -c ::relDir::$*.c -o $@
::end::
.PHONY: copy-bael
copy-bael:
	$(if $(BAEL_FILES),cp $(BAEL_FILES) .)

clean:
	find . \( -name '*.o' -o -name '*.d' \) -delete
	rm -f ::name::$(EXE_SUFFIX) objects.txt

.SUFFIXES:
