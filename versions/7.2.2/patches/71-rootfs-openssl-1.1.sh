# 71-rootfs-openssl-1.1.sh — OpenSSL 1.1 runtime libs from Ubuntu's focal libssl1.1 package.
#
# WHAT:  fetch_verify the libssl1.1 .deb ($LIBSSL1_1_DEB_URL/_SHA256 in version.env, pinned from
#        Ubuntu's signed focal-security index) and installs its libcrypto.so.1.1 + libssl.so.1.1
#        into /usr/lib/aarch64-linux-gnu with its copyright file; ldconfig.
# WHY:   Unitree's master_service is built against OpenSSL 1.1 (factory JetPack 5.1.1 / 20.04 has
#        libssl1.1 1.1.1f-1ubuntu2.22); 22.04 and 24.04 ship only OpenSSL 3. Additive.
#
# Sourced by apply_patches() with version.env, $DOWNLOADS $LFT $SUDO + helpers in scope.

_rfs="$LFT/rootfs"
_deb="$DOWNLOADS/$(basename "$LIBSSL1_1_DEB_URL")"
fetch_verify "$LIBSSL1_1_DEB_URL" "$LIBSSL1_1_DEB_SHA256" "$_deb"
need dpkg-deb
_x="$(mktemp -d)"
dpkg-deb -x "$_deb" "$_x"
for _l in libcrypto.so.1.1 libssl.so.1.1; do
    $SUDO install -D -m0644 "$_x/usr/lib/aarch64-linux-gnu/$_l" "$_rfs/usr/lib/aarch64-linux-gnu/$_l"
done
$SUDO install -D -m0644 "$_x/usr/share/doc/libssl1.1/copyright" "$_rfs/usr/share/doc/libssl1.1/copyright"
rm -rf "$_x"
$SUDO ldconfig -r "$_rfs"
ok "OpenSSL 1.1 libs installed from $(basename "$_deb")"
