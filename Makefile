
LBITS := $(shell getconf LONG_BIT)
MARCH ?= $(LBITS)
PREFIX ?= /usr/local
INSTALL_DIR ?= $(PREFIX)
INSTALL_BIN_DIR ?= $(PREFIX)/bin
INSTALL_LIB_DIR ?= $(PREFIX)/lib
INSTALL_INCLUDE_DIR ?= $(PREFIX)/include
LIBS = $(addsuffix .hdll,fmt ssl openal ui uv mysql sqlite nipa)
ARCH ?= $(shell uname -m)
HL_COMMIT_SHA ?= $(shell git rev-parse HEAD 2>/dev/null || echo unknown)
HL_COMMIT_NAME ?= $(shell (git log -1 --format=format:%s 2>/dev/null || printf unknown) | od -An -v -tx1 | tr -d ' \n' | sed 's/../\\x&/g')
HL_COMMIT_DATE ?= $(shell git log -1 --format=%cI 2>/dev/null || echo unknown)

CFLAGS = -Wall -O3 -fvisibility=hidden -MMD -MP
CPPFLAGS = -I src
LIBMINTA_LDFLAGS =
LIBMINTA_LDLIBS = -lm -lpthread
USE_LIBMINTA_LDFLAGS =
minta_LDLIBS = -ldl -lm
LIBEXT = so

PCRE_CPPFLAGS = -D PCRE2_CODE_UNIT_WIDTH=16
ifdef WITH_SYSTEM_PCRE2
LIBMINTA_LDLIBS += -lpcre2-16
else
PCRE_CPPFLAGS += -I include/pcre -D HAVE_CONFIG_H -D PCRE2_STATIC
PCRE = include/pcre/pcre2_auto_possess.o include/pcre/pcre2_chartables.o include/pcre/pcre2_compile.o \
	include/pcre/pcre2_config.o include/pcre/pcre2_context.o include/pcre/pcre2_convert.o \
	include/pcre/pcre2_dfa_match.o include/pcre/pcre2_error.o include/pcre/pcre2_extuni.o \
	include/pcre/pcre2_find_bracket.o include/pcre/pcre2_jit_compile.o include/pcre/pcre2_maketables.o \
	include/pcre/pcre2_match_data.o include/pcre/pcre2_match.o include/pcre/pcre2_newline.o \
	include/pcre/pcre2_ord2utf.o include/pcre/pcre2_pattern_info.o include/pcre/pcre2_script_run.o \
	include/pcre/pcre2_serialize.o include/pcre/pcre2_string_utils.o include/pcre/pcre2_study.o \
	include/pcre/pcre2_substitute.o include/pcre/pcre2_substring.o include/pcre/pcre2_tables.o \
	include/pcre/pcre2_ucd.o include/pcre/pcre2_valid_utf.o include/pcre/pcre2_xclass.o
endif

RUNTIME = src/gc.o src/trace.o

STD = src/std/array.o src/std/buffer.o src/std/bytes.o src/std/cast.o src/std/date.o src/std/error.o src/std/debug.o \
	src/std/file.o src/std/fun.o src/std/maps.o src/std/math.o src/std/obj.o src/std/random.o src/std/regexp.o \
	src/std/socket.o src/std/string.o src/std/sys.o src/std/types.o src/std/ucs2.o src/std/thread.o src/std/process.o \
	src/std/track.o

ifneq (,$(filter aarch64 arm64,$(ARCH)))
HL_JIT_BACKEND_OBJ = src/jit_aarch64.o src/jit_aarch64_emit.o
else
HL_JIT_BACKEND_OBJ = src/jit_x86_64.o
endif

UPDATER_OBJ = src/update/update.o src/update/update_util.o src/update/bael_update.o src/update/update_core.o src/update/update_http.o src/update/update_sha256.o
MINIZIP_OBJ = include/minizip-ng/mz_crypt.o include/minizip-ng/mz_os.o include/minizip-ng/mz_strm.o \
	include/minizip-ng/mz_strm_buf.o include/minizip-ng/mz_strm_mem.o include/minizip-ng/mz_strm_split.o \
	include/minizip-ng/mz_strm_zlib.o include/minizip-ng/mz_zip.o include/minizip-ng/mz_zip_rw.o
ifeq ($(OS),Windows_NT)
MINIZIP_OBJ += include/minizip-ng/mz_os_win32.o include/minizip-ng/mz_strm_os_win32.o
else
MINIZIP_OBJ += include/minizip-ng/mz_os_posix.o include/minizip-ng/mz_strm_os_posix.o
$(MINIZIP_OBJ): CPPFLAGS += -D_POSIX_C_SOURCE=200809L -D_DEFAULT_SOURCE
endif
HL_OBJ = src/code.o src/jit.o src/jit_emit.o src/jit_regs.o $(HL_JIT_BACKEND_OBJ) src/jit_dump.o src/main.o src/module.o src/reload.o src/debugger.o src/profile.o \
	$(UPDATER_OBJ) $(MINIZIP_OBJ) $(ZLIB_NG_OBJ)
$(UPDATER_OBJ): CPPFLAGS += -I src/update -I include/zlib-ng-compat -I include/zlib-ng
$(MINIZIP_OBJ): CPPFLAGS += -I src/update -I include/minizip-ng -I include/zlib-ng-compat -I include/zlib-ng

FMT_CPPFLAGS = -I include/mikktspace -I include/minimp3 -I include/spng -I include/zlib-ng-compat -I include/zlib-ng
FMT_CPPFLAGS += -D SPNG_STATIC -D SPNG_DISABLE_OPT -D ZLIB_COMPAT -D NO_FSEEKO -D WITH_ALL_FALLBACKS

FMT = libs/fmt/fmt.o libs/fmt/qoi.o libs/fmt/sha1.o include/mikktspace/mikktspace.o libs/fmt/mikkt.o libs/fmt/dxt.o
FMT += include/spng/spng.o
ZLIB_NG_OBJ = include/zlib-ng/arch/generic/adler32_c.o include/zlib-ng/arch/generic/adler32_fold_c.o \
	include/zlib-ng/arch/generic/chunkset_c.o include/zlib-ng/arch/generic/compare256_c.o \
	include/zlib-ng/arch/generic/crc32_braid_c.o include/zlib-ng/arch/generic/crc32_fold_c.o \
	include/zlib-ng/arch/generic/slide_hash_c.o include/zlib-ng/adler32.o include/zlib-ng/compress.o \
	include/zlib-ng/crc32.o include/zlib-ng/crc32_braid_comb.o include/zlib-ng/cpu_features.o \
	include/zlib-ng/deflate.o include/zlib-ng/deflate_fast.o include/zlib-ng/deflate_huff.o \
	include/zlib-ng/deflate_medium.o include/zlib-ng/deflate_quick.o include/zlib-ng/deflate_rle.o \
	include/zlib-ng/deflate_slow.o include/zlib-ng/deflate_stored.o include/zlib-ng/functable.o \
	include/zlib-ng/gzlib.o include/zlib-ng/gzread.o include/zlib-ng/gzwrite.o include/zlib-ng/infback.o \
	include/zlib-ng/inflate.o include/zlib-ng/inftrees.o include/zlib-ng/insert_string.o \
	include/zlib-ng/insert_string_roll.o include/zlib-ng/trees.o include/zlib-ng/uncompr.o \
	include/zlib-ng/zutil.o include/zlib-ng/arch/generic/crc32_chorba_c.o
FMT += $(ZLIB_NG_OBJ)
$(ZLIB_NG_OBJ): CPPFLAGS += -I include/zlib-ng-compat -I include/zlib-ng -D ZLIB_COMPAT -D NO_FSEEKO -D WITH_ALL_FALLBACKS
ifneq ($(OS),Windows_NT)
$(filter include/zlib-ng/gz%.o,$(ZLIB_NG_OBJ)): CPPFLAGS += -DZ_HAVE_UNISTD_H
endif

OPENAL = libs/openal/openal.o

SSL = libs/ssl/ssl.o

ifdef SSL_STATIC
SSL += include/mbedtls/library/aes.o include/mbedtls/library/aesce.o include/mbedtls/library/aesni.o \
	include/mbedtls/library/aria.o include/mbedtls/library/asn1parse.o include/mbedtls/library/asn1write.o \
	include/mbedtls/library/base64.o include/mbedtls/library/bignum.o include/mbedtls/library/bignum_core.o \
	include/mbedtls/library/bignum_mod.o include/mbedtls/library/bignum_mod_raw.o \
	include/mbedtls/library/block_cipher.o include/mbedtls/library/camellia.o include/mbedtls/library/ccm.o \
	include/mbedtls/library/chacha20.o include/mbedtls/library/chachapoly.o include/mbedtls/library/cipher.o \
	include/mbedtls/library/cipher_wrap.o include/mbedtls/library/cmac.o include/mbedtls/library/constant_time.o \
	include/mbedtls/library/ctr_drbg.o include/mbedtls/library/debug.o include/mbedtls/library/des.o \
	include/mbedtls/library/dhm.o include/mbedtls/library/ecdh.o include/mbedtls/library/ecdsa.o \
	include/mbedtls/library/ecjpake.o include/mbedtls/library/ecp.o include/mbedtls/library/ecp_curves.o \
	include/mbedtls/library/ecp_curves_new.o include/mbedtls/library/entropy.o include/mbedtls/library/entropy_poll.o \
	include/mbedtls/library/error.o include/mbedtls/library/gcm.o include/mbedtls/library/hkdf.o \
	include/mbedtls/library/hmac_drbg.o include/mbedtls/library/lmots.o include/mbedtls/library/lms.o \
	include/mbedtls/library/md.o include/mbedtls/library/md5.o include/mbedtls/library/memory_buffer_alloc.o \
	include/mbedtls/library/mps_reader.o include/mbedtls/library/mps_trace.o include/mbedtls/library/net_sockets.o \
	include/mbedtls/library/nist_kw.o include/mbedtls/library/oid.o include/mbedtls/library/padlock.o \
	include/mbedtls/library/pem.o include/mbedtls/library/pk.o include/mbedtls/library/pk_ecc.o \
	include/mbedtls/library/pk_wrap.o include/mbedtls/library/pkcs12.o include/mbedtls/library/pkcs5.o \
	include/mbedtls/library/pkcs7.o include/mbedtls/library/pkparse.o include/mbedtls/library/pkwrite.o \
	include/mbedtls/library/platform.o include/mbedtls/library/platform_util.o include/mbedtls/library/poly1305.o \
	include/mbedtls/library/psa_crypto.o include/mbedtls/library/psa_crypto_aead.o include/mbedtls/library/psa_crypto_cipher.o \
	include/mbedtls/library/psa_crypto_client.o include/mbedtls/library/psa_crypto_driver_wrappers_no_static.o \
	include/mbedtls/library/psa_crypto_ecp.o include/mbedtls/library/psa_crypto_ffdh.o \
	include/mbedtls/library/psa_crypto_hash.o include/mbedtls/library/psa_crypto_mac.o \
	include/mbedtls/library/psa_crypto_pake.o include/mbedtls/library/psa_crypto_rsa.o \
	include/mbedtls/library/psa_crypto_se.o include/mbedtls/library/psa_crypto_slot_management.o \
	include/mbedtls/library/psa_crypto_storage.o include/mbedtls/library/psa_its_file.o \
	include/mbedtls/library/psa_util.o include/mbedtls/library/ripemd160.o include/mbedtls/library/rsa.o \
	include/mbedtls/library/rsa_alt_helpers.o include/mbedtls/library/sha1.o include/mbedtls/library/sha256.o \
	include/mbedtls/library/sha3.o include/mbedtls/library/sha512.o include/mbedtls/library/ssl_cache.o \
	include/mbedtls/library/ssl_ciphersuites.o include/mbedtls/library/ssl_client.o include/mbedtls/library/ssl_cookie.o \
	include/mbedtls/library/ssl_debug_helpers_generated.o include/mbedtls/library/ssl_msg.o \
	include/mbedtls/library/ssl_ticket.o include/mbedtls/library/ssl_tls.o include/mbedtls/library/ssl_tls12_client.o \
	include/mbedtls/library/ssl_tls12_server.o include/mbedtls/library/ssl_tls13_client.o \
	include/mbedtls/library/ssl_tls13_generic.o include/mbedtls/library/ssl_tls13_keys.o \
	include/mbedtls/library/ssl_tls13_server.o include/mbedtls/library/threading.o include/mbedtls/library/timing.o \
	include/mbedtls/library/version.o include/mbedtls/library/version_features.o include/mbedtls/library/x509.o \
	include/mbedtls/library/x509_create.o include/mbedtls/library/x509_crl.o include/mbedtls/library/x509_crt.o \
	include/mbedtls/library/x509_csr.o include/mbedtls/library/x509write.o include/mbedtls/library/x509write_crt.o \
	include/mbedtls/library/x509write_csr.o
SSL_CPPFLAGS = -I libs/ssl -I include/mbedtls/include -D MBEDTLS_USER_CONFIG_FILE=\"mbedtls_user_config.h\"
else
ssl_LDLIBS = -lmbedtls -lmbedx509 -lmbedcrypto
endif

UV = libs/uv/uv.o

UI = libs/ui/ui_stub.o

MYSQL = libs/mysql/socket.o libs/mysql/sha1.o libs/mysql/my_proto.o libs/mysql/my_api.o libs/mysql/mysql.o

SQLITE = libs/sqlite/sqlite.o

NIPA = libs/nipa/mikkt.o libs/nipa/meshoptimizer.o libs/nipa/vhacd.o libs/nipa/renderdoc.o
NIPA += include/mikktspace/mikktspace.o
NIPA += include/meshoptimizer/allocator.o include/meshoptimizer/clusterizer.o \
	include/meshoptimizer/indexanalyzer.o include/meshoptimizer/indexcodec.o \
	include/meshoptimizer/indexgenerator.o include/meshoptimizer/meshletcodec.o \
	include/meshoptimizer/meshletutils.o include/meshoptimizer/opacitymap.o \
	include/meshoptimizer/overdrawoptimizer.o include/meshoptimizer/partition.o \
	include/meshoptimizer/quantization.o include/meshoptimizer/rasterizer.o include/meshoptimizer/remesher.o \
	include/meshoptimizer/simplifier.o include/meshoptimizer/spatialorder.o \
	include/meshoptimizer/stripifier.o include/meshoptimizer/tangentspace.o \
	include/meshoptimizer/vcacheoptimizer.o include/meshoptimizer/vertexcodec.o \
	include/meshoptimizer/vertexfilter.o include/meshoptimizer/vfetchoptimizer.o
NIPA_CPPFLAGS = -I include/mikktspace -I include/meshoptimizer -I include/vhacd -I include/renderdoc

LIB = ${PCRE} ${RUNTIME} ${STD}

BOOT = src/_main.o

UNAME := $(shell uname)

# Cygwin / mingw
ifeq ($(OS),Windows_NT)

EXE_SUFFIX = .exe
LIBEXT = dll
RELEASE_NAME=win
# VS variables are for packaging Visual Studio builds
VS_RUNTIME_LIBRARY ?= c:/windows/system32/vcruntime140.dll

ifeq ($(MARCH),32)
CFLAGS += -msse2 -mfpmath=sse
CC=i686-pc-cygwin-gcc
BUILD_DIR = Release
VS_OPENAL_LIBRARY ?= include/openal/bin/Win32/soft_oal.dll
else
BUILD_DIR = x64/Release
VS_OPENAL_LIBRARY ?= include/openal/bin/Win64/soft_oal.dll
endif

ifneq (, $(findstring MINGW64, $(UNAME)))
CFLAGS += -municode
LIBMINTA_LDLIBS += -lws2_32 -lwsock32
minta_LDLIBS = -lm
minta_LDLIBS += -lwinhttp
hlc_LDLIBS = -ldbghelp
ssl_LDLIBS += -lcrypt32 -lbcrypt -lws2_32
mysql_LDLIBS += -lws2_32 -lwsock32
endif

else ifeq ($(UNAME),Darwin)

# Mac
LIBEXT=dylib

BREW_PREFIX := $(shell brew --prefix)
# prefixes for keg-only packages
BREW_OPENAL_PREFIX := $(shell brew --prefix openal-soft)
CFLAGS += -arch $(ARCH)
CPPFLAGS += -I include -I $(BREW_PREFIX)/include
$(MINIZIP_OBJ): CPPFLAGS += -D_DARWIN_C_SOURCE

OPENAL_CPPFLAGS = -I $(BREW_OPENAL_PREFIX)/include -Dopenal_soft

ifdef OSX_SDK
ISYSROOT = $(shell xcrun --sdk macosx$(OSX_SDK) --show-sdk-path)
CFLAGS += -isysroot $(ISYSROOT)
endif

LDFLAGS += -L$(BREW_PREFIX)/lib
openal_LDFLAGS = -L$(BREW_OPENAL_PREFIX)/lib
openal_LDLIBS = -lopenal
ssl_LDLIBS += -framework Security -framework CoreFoundation
RELEASE_NAME = osx

# Mac native debug
ifneq ($(ARCH),arm64)
HL_DEBUG = include/mdbg/mdbg.o include/mdbg/mach_excServer.o include/mdbg/mach_excUser.o
LIB += ${HL_DEBUG}
endif

minta_LDLIBS += -lcurl
LIBMINTA_LDFLAGS += -install_name @rpath/libminta.dylib
USE_LIBMINTA_LDFLAGS = -rpath @executable_path -rpath $(INSTALL_LIB_DIR)
HDLL_LDFLAGS += -install_name @rpath/$@
else

# Linux
minta_LDLIBS += -lcurl
ifeq (,$(filter aarch64 arm64,$(ARCH)))
CFLAGS += -m$(MARCH)
endif
CFLAGS += -fPIC -pthread -fno-omit-frame-pointer
LDFLAGS += -Wl,--no-undefined
USE_LIBMINTA_LDFLAGS = -Wl,-rpath,.:'$$ORIGIN':$(INSTALL_LIB_DIR)

ifeq ($(MARCH),32)
CFLAGS += -msse2 -mfpmath=sse
CPPFLAGS += -I /usr/include/i386-linux-gnu
fmt_LDFLAGS = -L/opt/libjpeg-turbo/lib
else
fmt_LDFLAGS = -L/opt/libjpeg-turbo/lib64
endif

openal_LDLIBS = -lopenal
RELEASE_NAME = linux

endif

ifdef DEBUG
CFLAGS += -g
endif

C23_FLAG := $(shell for flag in -std=c23 -std=c2x; do printf '%s\n' 'int main(void) { void *p = nullptr; return p != nullptr; }' | $(CC) $$flag -Werror -x c -fsyntax-only - >/dev/null 2>&1 && { echo $$flag; break; }; done)
ifeq ($(C23_FLAG),)
$(error MintaVM and HLC require a C23 compiler with nullptr support ($(CC)))
endif
override CFLAGS := $(filter-out -std=%,$(CFLAGS)) $(C23_FLAG)

LDFLAGS += $(CFLAGS)

LIBMINTA = libminta.$(LIBEXT)
HL = minta$(EXE_SUFFIX)
MINTA_COMPAT_COMMAND = hl$(EXE_SUFFIX)
HLC = hlc$(EXE_SUFFIX)


ifeq ($(OS),Windows_NT)
MINTA_COMPAT = libhl.dll
else ifeq ($(UNAME),Darwin)
MINTA_COMPAT = libhl.dylib libhl.1.dylib libhl.2.dylib
else
MINTA_COMPAT = libhl.so libhl.so.1 libhl.so.2
endif

all: $(LIBMINTA) $(MINTA_COMPAT) libs $(HL) $(MINTA_COMPAT_COMMAND)

ZLIB_NG_SOURCES = $(ZLIB_NG_OBJ:.o=.c)
MINIZIP_SOURCES = $(MINIZIP_OBJ:.o=.c)
MISSING_ZLIB_NG_SOURCES := $(filter-out $(wildcard $(ZLIB_NG_SOURCES)),$(ZLIB_NG_SOURCES))
MISSING_MINIZIP_SOURCES := $(filter-out $(wildcard $(MINIZIP_SOURCES)),$(MINIZIP_SOURCES))
MISSING_ARCHIVE_SOURCES := $(MISSING_ZLIB_NG_SOURCES) $(MISSING_MINIZIP_SOURCES)

ifneq ($(strip $(MISSING_ARCHIVE_SOURCES)),)
$(MISSING_ARCHIVE_SOURCES): | archive-sources
	@test -f $@

$(UPDATER_OBJ) $(MINIZIP_OBJ): | archive-sources

ifneq ($(MISSING_ZLIB_NG_SOURCES),)
$(FMT): | archive-sources
endif

.PHONY: archive-sources
archive-sources:
	cmake -S other/cmake/archive-sources -B build-archive-sources
endif

ifeq ($(OS),Windows_NT)
OBJDUMP ?= objdump

libhl.def: $(LIBMINTA)
	printf 'LIBRARY libhl\nEXPORTS\n' > $@
	$(OBJDUMP) -p $< | awk '/^[ 	]*\[[ 	]*[0-9]+\][ 	]+[A-Za-z_]/ { printf "    %s=libminta.%s\n", $$NF, $$NF }' >> $@

libhl.dll: libhl.def
	$(CC) -shared -nostdlib -Wl,--entry,0 -Wl,--out-implib,libhl.dll.a $< -o $@
else
$(MINTA_COMPAT): $(LIBMINTA)
	ln -sf $(LIBMINTA) $@
endif


$(MINTA_COMPAT_COMMAND): $(HL)
ifeq ($(OS),Windows_NT)
	cp $< $@
else
	ln -sf $(HL) $@
endif

install:
	$(UNAME)==Darwin && ${MAKE} uninstall
	mkdir -p $(INSTALL_BIN_DIR)
	cp -P $(HL) $(MINTA_COMPAT_COMMAND) $(INSTALL_BIN_DIR)
	mkdir -p $(INSTALL_LIB_DIR)
	cp $(LIBS) $(INSTALL_LIB_DIR)
	cp -P $(LIBMINTA) $(MINTA_COMPAT) $(wildcard libhl.dll.a) $(INSTALL_LIB_DIR)
	mkdir -p $(INSTALL_INCLUDE_DIR)
	cp src/hl.h src/hl_ffi.h src/hlc.h src/hlc_main.c $(INSTALL_INCLUDE_DIR)

uninstall:
	rm -f $(INSTALL_BIN_DIR)/$(HL) $(INSTALL_BIN_DIR)/$(MINTA_COMPAT_COMMAND) $(INSTALL_LIB_DIR)/$(LIBMINTA) $(addprefix $(INSTALL_LIB_DIR)/,$(MINTA_COMPAT)) $(addprefix $(INSTALL_LIB_DIR)/,$(LIBS))
	rm -f $(INSTALL_INCLUDE_DIR)/hl.h $(INSTALL_INCLUDE_DIR)/hl_ffi.h $(INSTALL_INCLUDE_DIR)/hlc.h $(INSTALL_INCLUDE_DIR)/hlc_main.c

libs: $(LIBS)

src/std/regexp.o $(PCRE): CPPFLAGS += $(PCRE_CPPFLAGS)
$(LIB): CPPFLAGS += -D LIBMINTA_EXPORTS
$(LIBMINTA): $(LIB)
	$(CC) $(LDFLAGS) $(LIBMINTA_LDFLAGS) -shared $^ $(LIBMINTA_LDLIBS) -o $@

$(HL): $(HL_OBJ) $(LIBMINTA)
$(HLC): $(BOOT) $(LIBMINTA)
src/main.o src/update/update_main.o: CPPFLAGS += -DHL_COMMIT_SHA='"$(HL_COMMIT_SHA)"'
src/main.o: CPPFLAGS += -DHL_COMMIT_NAME='"$(HL_COMMIT_NAME)"'
src/main.o: CPPFLAGS += -DHL_COMMIT_DATE='"$(HL_COMMIT_DATE)"'
$(HL) $(HLC):
	$(CC) $(LDFLAGS) $(USE_LIBMINTA_LDFLAGS) $^ $($@_LDLIBS) -o $@

%.hdll: HDLL_LINK = $(CC) $(LDFLAGS)
%.hdll:
	$(HDLL_LINK) $(USE_LIBMINTA_LDFLAGS) $(HDLL_LDFLAGS) $($*_LDFLAGS) -shared $^ $($*_LDLIBS) -o $@

$(FMT): CPPFLAGS += $(FMT_CPPFLAGS)
fmt_LDLIBS = -lz -lturbojpeg -lvorbisfile -lm
fmt.hdll: $(FMT) $(LIBMINTA)

$(OPENAL): CPPFLAGS += $(OPENAL_CPPFLAGS)
openal.hdll: $(OPENAL) $(LIBMINTA)

$(SSL): CPPFLAGS += $(SSL_CPPFLAGS)
# force rebuild ssl.o in case we mix SSL_STATIC with normal build
.PHONY: libs/ssl/ssl.o
libs/ssl/ssl.o: libs/ssl/ssl.c
	$(CC) $(CFLAGS) $(CPPFLAGS) -c -o $@ $<
ssl.hdll: $(SSL) $(LIBMINTA)

ui.hdll: $(UI) $(LIBMINTA)

uv_LDLIBS = -luv
uv.hdll: $(UV) $(LIBMINTA)

mysql.hdll: $(MYSQL) $(LIBMINTA)

sqlite_LDLIBS = -lsqlite3
sqlite.hdll: $(SQLITE) $(LIBMINTA)

CXXFLAGS:=$(filter-out -std=%,$(CFLAGS)) -std=c++11

$(NIPA): CPPFLAGS += $(NIPA_CPPFLAGS)
nipa_LDLIBS = -ldl
nipa.hdll: HDLL_LINK = $(CXX) $(LDFLAGS)
nipa.hdll: $(NIPA) $(LIBMINTA)

release: release_prepare release_$(RELEASE_NAME)

release_haxelib:
	${MAKE} HLIB=minta release_haxelib_package
	${MAKE} HLIB=openal release_haxelib_package

ifeq ($(HLIB),minta)
HLDIR=other/haxelib
HLPACK=templates hlmem memory.hxml Run.hx
else
HLDIR=libs/$(HLIB)
endif
HLPACK=$(HLIB) src include cmake CMakeLists.txt *.h *.c

release_haxelib_package:
	rm -rf $(HLIB)_release
	mkdir $(HLIB)_release
	(cd $(HLDIR) && cp -R $(HLPACK) haxelib.json $(CURDIR)/$(HLIB)_release | true)
	zip -r $(HLIB).zip $(HLIB)_release
	haxelib submit $(HLIB).zip
	rm -rf $(HLIB)_release

BUILD_DIR ?= .
PACKAGE_NAME = $(eval PACKAGE_NAME := minta-$(shell $(BUILD_DIR)/$(HL) --version)-$(RELEASE_NAME))$(PACKAGE_NAME)

release_prepare:
	rm -rf $(PACKAGE_NAME)
	mkdir $(PACKAGE_NAME)
	mkdir $(PACKAGE_NAME)/include
	cp src/hl.h src/hl_ffi.h src/hlc.h src/hlc_main.c $(PACKAGE_NAME)/include

release_win:
	cp $(addprefix $(BUILD_DIR)/,$(HL) $(MINTA_COMPAT_COMMAND) libminta.dll libminta.lib libhl.dll libhl.lib) $(wildcard $(addprefix $(BUILD_DIR)/,$(LIBS) $(LIBS:.hdll=.lib))) $(PACKAGE_NAME)
	cp $(VS_RUNTIME_LIBRARY) $(PACKAGE_NAME)
	cp $(VS_OPENAL_LIBRARY) $(PACKAGE_NAME)/OpenAL32.dll
	# 7z switches: https://sevenzip.osdn.jp/chm/cmdline/switches/
	7z a -spf -y -mx9 -bt $(PACKAGE_NAME).zip $(PACKAGE_NAME)
	rm -rf $(PACKAGE_NAME)

release_linux release_osx:
	cp -P $(HL) $(MINTA_COMPAT_COMMAND) $(LIBMINTA) $(MINTA_COMPAT) $(wildcard $(LIBS)) $(PACKAGE_NAME)
	tar -cvzf $(PACKAGE_NAME).tar.gz $(PACKAGE_NAME)
	rm -rf $(PACKAGE_NAME)

codesign_osx:
	sudo security delete-identity -c minta-cert || echo
	echo "[req]\ndistinguished_name=codesign_dn\n[codesign_dn]\ncommonName=minta-cert\n[v3_req]\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=critical,codeSigning" > openssl.cnf
	openssl req -x509 -newkey rsa:4096 -keyout key.pem -nodes -days 365 -subj '/CN=minta-cert' -outform der -out cert.cer -extensions v3_req -config openssl.cnf
	sudo security add-trusted-cert -d -k /Library/Keychains/System.keychain cert.cer
	sudo security import key.pem -k /Library/Keychains/System.keychain -A
	codesign --entitlements other/osx/entitlements.xml -fs minta-cert $(HL)
	rm key.pem cert.cer openssl.cnf

# restrict built in rules to only handle cpp, c and o files
.SUFFIXES:
.SUFFIXES: .cpp .c .o

ALL_OBJS = ${STD} ${BOOT} ${RUNTIME} ${PCRE} ${HL_OBJ} ${FMT} ${SDL} ${SSL} ${OPENAL} ${UI} ${UV} ${MYSQL} ${SQLITE} ${NIPA} ${HL_DEBUG}
DEPS = $(ALL_OBJS:.o=.d)

clean_o:
	rm -f ${STD} ${BOOT} ${RUNTIME} ${PCRE} ${HL_OBJ} ${FMT} ${SSL} ${OPENAL} ${UI} ${UV} ${MYSQL} ${SQLITE} ${NIPA} ${HL_DEBUG} ${ALL_OBJS} ${DEPS}

clean: clean_o
	rm -f $(HL) $(MINTA_COMPAT_COMMAND) $(HLC) $(LIBMINTA) $(MINTA_COMPAT) libhl.def libhl.dll.a $(LIBS)

.PHONY: libs release

-include $(DEPS)
