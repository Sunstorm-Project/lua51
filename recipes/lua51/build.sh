PKG_CODE="SSTlua51"
VERSION="5.1.5"
URL="https://www.lua.org/ftp/lua-5.1.5.tar.gz"
SHA256="2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333"

build_lua51() {
    banner "Building: lua51 ${VERSION}"
    local staging_destination="${STAGING}/lua51"
    rm -rf "$staging_destination" "${WORK}/lua-${VERSION}"

    download "${URL}" "${SOURCES}/lua-${VERSION}.tar.gz"
    verify_sha256 "${SOURCES}/lua-${VERSION}.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/lua-${VERSION}.tar.gz"

    cd "${WORK}/lua-${VERSION}"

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
        MYLIBS="${COMMON_LIBS} -ldl"

    log "  Installing Lua 5.1 to staging..."
    logged_make "${LOGS}/lua51-install.log" install \
        INSTALL_TOP="${staging_destination}${PREFIX}"

    # Stage headers and libs for downstream (Mudlet needs lua5.1)
    cp -rP "${staging_destination}${PREFIX}/lib"/liblua.* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp "${staging_destination}${PREFIX}/include"/*.h "${SYSROOT}${PREFIX}/include/" 2>/dev/null || true
    # Create lua5.1 symlinks that Mudlet's FindLua51 expects
    (cd "${SYSROOT}${PREFIX}/lib" && ln -sf liblua.a liblua5.1.a 2>/dev/null || true)
    mkdir -p "${SYSROOT}${PREFIX}/lib/pkgconfig"
    cat > "${SYSROOT}${PREFIX}/lib/pkgconfig/lua5.1.pc" <<LUAPC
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
