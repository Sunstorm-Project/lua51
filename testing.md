# Lua 5.1.5 testing

The first Sunstorm package installed on Solaris 7 in an emulated
SPARCstation 4. Package status showed a complete installation, and
`ldd -r` resolved the interpreter and compiler against the installed
libraries. The interpreter reported Lua 5.1.5 and executed bytecode
compiled by `luac`.

After installation, run the following test in a writable directory.

```sh
cat > smoke.lua <<'LUA'
local t = {1, 2, 3}
assert(table.concat(t, ",") == "1,2,3")
assert(string.format("%04d", 42) == "0042")
print("Lua bytecode and standard library passed")
LUA
/opt/sst/bin/lua -v
/opt/sst/bin/luac -o smoke.luac smoke.lua
/opt/sst/bin/lua smoke.luac
```
