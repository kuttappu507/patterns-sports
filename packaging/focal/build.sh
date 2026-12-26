#!/bin/bash
set -euo pipefail
# Build only inside the disposable CI checkout. Restore the manifest on exit.
root=$PWD
cd src-tauri
cp Cargo.toml /tmp/psams-Cargo.toml
trap 'cp /tmp/psams-Cargo.toml "$root/src-tauri/Cargo.toml"' EXIT
pkg-config --modversion webkit2gtk-4.0 libsoup-2.4
export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16 CARGO_PROFILE_RELEASE_OPT_LEVEL=1
cargo fetch -q --target x86_64-unknown-linux-gnu
mkdir focal-deps
cp -r "$CARGO_HOME"/registry/src/index.*/{tauri-2.*,glib-sys-*,gobject-sys-*,gio-sys-*,pango-sys-*,gdk-sys-*,gtk-sys-*,soup3-sys-*,soup3-0.*,javascriptcore-rs-sys-*,webkit2gtk-sys-*} focal-deps/
cd focal-deps
# The Focal API does not expose POST bodies to custom scheme handlers.
# Use Tauri's own message bridge for invokes.
sed -i "s/const canUseCustomProtocol = osName !== 'android'/const canUseCustomProtocol = false/" tauri-2.*/scripts/ipc-protocol.js
grep -q 'const canUseCustomProtocol = false' tauri-2.*/scripts/ipc-protocol.js

for dir in */; do
  name=$(sed -n 's/^name = "\(.*\)"$/\1/p' "$dir/Cargo.toml" | head -1)
  echo "$name = { path = \"focal-deps/$dir\" }"
done > paths
sed -i 's/webkit2gtk-4.1/webkit2gtk-4.0/g;s/javascriptcoregtk-4.1/javascriptcoregtk-4.0/g;s/libsoup-3.0/libsoup-2.4/g;s/^version = "3.0"$/version = "2.70"/' */Cargo.toml
sed -i 's/soup_message_headers_ref(/psams_headers_copy(/g;s/soup_message_headers_unref(/soup_message_headers_free(/g;s/soup_cookie_get_expires(/psams_cookie_expires(/g;s/soup_cookie_set_expires(/psams_set_expires(/g' soup3-sys-*/src/lib.rs soup3-0.*/src/auto/{message_headers,cookie}.rs
# libsoup 2 headers are boxed values. Shared would retain the borrowed
# pointer and discard the copy, freeing WebKit's headers twice.
sed -i 's/Shared<ffi::SoupMessageHeaders>/Boxed<ffi::SoupMessageHeaders>/;s/ unref =>/ free =>/;s/ ref =>/ copy =>/;s/psams_headers_copy(ptr)/psams_headers_copy(ptr as *mut _)/' soup3-0.*/src/auto/message_headers.rs
head -22 soup3-0.*/src/auto/message_headers.rs
grep -q 'Boxed<ffi::SoupMessageHeaders>' soup3-0.*/src/auto/message_headers.rs
sed -i 's/from_glib_none(ffi::psams_cookie_expires/from_glib_full(ffi::psams_cookie_expires/' soup3-0.*/src/auto/cookie.rs
# Limit pkg-config probes to Focal. The linker must still resolve
# every symbol and the installed executable is checked with ldd -r.
sed -i -E '/metadata.system-deps/,/^$/ s/^version = "2\.(6[6-9]|[7-9][0-9])[^"]*"/version = "2.64"/' {glib,gobject,gio}-sys-*/Cargo.toml
sed -i -E '/metadata.system-deps/,/^$/ s/^version = "2\.4[0-9][^"]*"/version = "2.38"/' webkit2gtk-sys-*/Cargo.toml
sed -i -E '/metadata.system-deps/,/^$/ s/^version = "1\.(4[6-9]|5[0-9])[^"]*"/version = "1.44"/' pango-sys-*/Cargo.toml
cd ..
printf '\n[patch.crates-io]\n' >> Cargo.toml
cat focal-deps/paths >> Cargo.toml
gcc -Werror=implicit-function-declaration -fPIC -c ../packaging/focal/http.c $(pkg-config --cflags libsoup-2.4) -o /tmp/http.o
cargo rustc --features tauri/custom-protocol --release --bin ps-ams -- -C link-arg=/tmp/http.o
cd ..
bash packaging/focal/package.sh
