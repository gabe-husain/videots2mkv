#!/bin/bash
# Build a double-clickable macOS installer package.
#
#   ./scripts/build-pkg.sh 1.0.0   ->  dist/videots2mkv-1.0.0.pkg
#
# The payload goes to /usr/local; a postinstall script drops the Finder
# service into the installing user's ~/Library/Services, because a package
# cannot write into a home directory directly.

set -euo pipefail
cd "$(dirname "$0")/.."
export COPYFILE_DISABLE=1

VERSION="${1:-$(./bin/videots2mkv --version | cut -d' ' -f2)}"
IDENT="com.gabehusain.videots2mkv"
SERVICE="Rip VIDEO_TS to MKV.workflow"
BUILD="build"; DIST="dist"

rm -rf "$BUILD" "$DIST"
mkdir -p "$BUILD/root/usr/local/bin" \
         "$BUILD/root/usr/local/share/videots2mkv" \
         "$BUILD/scripts" "$DIST"

install -m 0755 bin/videots2mkv       "$BUILD/root/usr/local/bin/videots2mkv"
install -m 0755 bin/videots2mkv-smoke "$BUILD/root/usr/local/bin/videots2mkv-smoke"
cp -R "services/$SERVICE" "$BUILD/root/usr/local/share/videots2mkv/$SERVICE"

cat > "$BUILD/scripts/postinstall" <<'POST'
#!/bin/bash
# Install the Finder service for the user who is actually logged in — the
# installer itself runs as root, whose home directory is not theirs.
set -eu
SERVICE="Rip VIDEO_TS to MKV.workflow"
SRC="/usr/local/share/videots2mkv/$SERVICE"
USER_NAME="$(stat -f '%Su' /dev/console)"
[ -n "$USER_NAME" ] && [ "$USER_NAME" != root ] || exit 0
USER_HOME="$(dscl . -read "/Users/$USER_NAME" NFSHomeDirectory | awk '{print $2}')"
[ -d "$USER_HOME" ] || exit 0
DEST="$USER_HOME/Library/Services"
mkdir -p "$DEST"
rm -rf "$DEST/$SERVICE"
cp -R "$SRC" "$DEST/$SERVICE"
chown -R "$USER_NAME" "$DEST/$SERVICE"
sudo -u "$USER_NAME" /System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
sudo -u "$USER_NAME" killall Finder >/dev/null 2>&1 || true
exit 0
POST
chmod +x "$BUILD/scripts/postinstall"

# Strip extended attributes, or macOS writes AppleDouble "._" twins of every
# file into the payload.
xattr -rc "$BUILD/root" 2>/dev/null || true
find "$BUILD/root" -name '._*' -delete 2>/dev/null || true

pkgbuild --root "$BUILD/root" \
         --scripts "$BUILD/scripts" \
         --identifier "$IDENT" \
         --version "$VERSION" \
         --install-location / \
         "$BUILD/component.pkg"

cat > "$BUILD/distribution.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
    <title>videots2mkv $VERSION</title>
    <organization>com.gabehusain</organization>
    <options customize="never" require-scripts="false" hostArchitectures="arm64,x86_64"/>
    <volume-check><allowed-os-versions><os-version min="11.0"/></allowed-os-versions></volume-check>
    <welcome file="welcome.html" mime-type="text/html"/>
    <license file="license.txt" mime-type="text/plain"/>
    <pkg-ref id="$IDENT"/>
    <choices-outline><line choice="default"><line choice="$IDENT"/></line></choices-outline>
    <choice id="default"/>
    <choice id="$IDENT" visible="false"><pkg-ref id="$IDENT"/></choice>
    <pkg-ref id="$IDENT" version="$VERSION" onConclusion="none">component.pkg</pkg-ref>
</installer-gui-script>
XML

mkdir -p "$BUILD/resources"
cp LICENSE "$BUILD/resources/license.txt"
cat > "$BUILD/resources/welcome.html" <<'HTML'
<html><body style="font-family:-apple-system,sans-serif;font-size:13px;line-height:1.5">
<p>This installs <b>videots2mkv</b>, which converts DVD <code>VIDEO_TS</code>
folders into playable MKV files.</p>
<p>It installs:</p>
<ul>
  <li>the <code>videots2mkv</code> command in <code>/usr/local/bin</code></li>
  <li>a <b>Rip VIDEO_TS to MKV</b> entry in Finder's right-click
      <b>Services</b> menu</li>
</ul>
<p><b>ffmpeg is required</b> and is not bundled. Install it with
<code>brew install ffmpeg</code>. MakeMKV is optional but recommended.
After installing, run <code>videots2mkv --check</code> to confirm.</p>
<p>Nothing is sent anywhere. The tool makes no network connections.</p>
</body></html>
HTML

productbuild --distribution "$BUILD/distribution.xml" \
             --resources "$BUILD/resources" \
             --package-path "$BUILD" \
             "$DIST/videots2mkv-$VERSION.pkg"

echo
echo "built dist/videots2mkv-$VERSION.pkg"
