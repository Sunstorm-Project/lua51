PKG_CODE="SSTlua51"
VERSION="5.1.5"
URL="https://www.lua.org/ftp/lua-5.1.5.tar.gz"
SHA256="2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333"

build_lua51() {
    banner "Building: lua51 ${VERSION}"
    local staging_destination="${STAGING}/lua51"
    rm -rf "$staging_destination" "${WORK}/lua-${VERSION}"

    download "${URL}" "${SOURCES}/lua-${VERSION}.tar.gz" || return 1
    verify_sha256 "${SOURCES}/lua-${VERSION}.tar.gz" "${SHA256}" || return 1
    tar -xf "${SOURCES}/lua-${VERSION}.tar.gz" -C "$WORK" || return 1
    cd "${WORK}/lua-${VERSION}" || return 1

    # Lua uses a plain Makefile, not autoconf.
    # CPPFLAGS folded into MYCFLAGS because lua's Makefile has no separate CPPFLAGS concept.
    # Build for Solaris (generic posix target works)
    log "  Building Lua 5.1..."
    # Bypass lua-5.1.5's broken posix target.  src/Makefile's posix target
    # hardcodes "$(MAKE) all MYCFLAGS=-DLUA_USE_POSIX", which is a command-line
    # override that THROWS AWAY the parent make's MYCFLAGS that we set here.
    # Result: --sysroot, override -isystem, and -I get dropped, gcc can't
    # find assert.h in the cross sysroot.  Invoke 'make -C src all' directly
    # with our full MYCFLAGS so nothing overrides them.
    logged_make "${LOGS}/lua51-make.log" -C src all \
        CC="${CC}" \
        AR="${AR} rcu" \
        RANLIB="${RANLIB}" \
        MYCFLAGS="${COMMON_CFLAGS} ${COMMON_CPPFLAGS} -DLUA_USE_POSIX -DLUA_USE_DLOPEN" \
        MYLDFLAGS="${COMMON_LDFLAGS}" \
        MYLIBS="${COMMON_LIBS} -ldl" || return 1

    log "  Installing Lua 5.1 to staging..."
    logged_make "${LOGS}/lua51-install.log" install \
        INSTALL_TOP="${staging_destination}${PREFIX}" || return 1

    # Stage headers and libs for downstream (Mudlet needs lua5.1)
    local sysroot_prefix="${SYSROOT}${PREFIX}"
    mkdir -p "${sysroot_prefix}/include" "${sysroot_prefix}/lib/pkgconfig" || return 1
    cp -p "${staging_destination}${PREFIX}/lib/liblua.a" "${sysroot_prefix}/lib/" || return 1
    cp -p "${staging_destination}${PREFIX}/include/"*.h "${sysroot_prefix}/include/" || return 1
    ln -sf liblua.a "${sysroot_prefix}/lib/liblua5.1.a" || return 1
    cat > "${sysroot_prefix}/lib/pkgconfig/lua5.1.pc" <<LUAPC || return 1
prefix=${PREFIX}
exec_prefix=\${prefix}
libdir=\${exec_prefix}/lib
includedir=\${prefix}/include

Name: Lua
Description: An Extensible Extension Language
Version: ${VERSION}
Libs: -L\${libdir} -llua -lm
Cflags: -I\${includedir}
LUAPC

    pkg_staging "${PKG_CODE}" "${VERSION}" "${staging_destination}" "${PACKAGES_DIR}/lua51"
}
