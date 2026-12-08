#!/bin/zsh
# Build, sign, check and upload to App Store Connect.
#   tools/release.sh <build number> <work folder> [--upload]
#
# The team has no registered devices, so Xcode cannot sign an archive itself.
# An unsigned archive carries no entitlements, and exporting it drops the App
# Group (widgets then see no place). So we write them in with an ad-hoc
# signature first; the export keeps them and re-signs for the store.
set -e
build=$1 out=$2
[[ -n $build && -n $out ]] || { echo "usage: tools/release.sh <build> <work folder> [--upload]"; exit 2 }
cd ${0:A:h}/..
# The glasses testers' build passes its own project and entitlements (apps/meta-glasses/ios/testers.py).
project=${PROJECT:-MuslimSalat.xcodeproj}
entitlements=${APP_ENTITLEMENTS:-Config/App.entitlements}
archive=$out/MuslimSalat.xcarchive
rm -rf $archive $out/export $out/ipa
mkdir -p $out

xcodebuild archive -project $project -scheme MuslimSalat -destination 'generic/platform=iOS' \
  -archivePath $archive -derivedDataPath $out/build CODE_SIGNING_ALLOWED=NO CURRENT_PROJECT_VERSION=$build > $out/archive.log

app=Payload/MuslimSalat.app
# Inner bundles first.
bundles=(
  "Watch/MuslimSalat.app/PlugIns/SalatWidgets.appex:../apple-watch/Widgets.entitlements"
  "Watch/MuslimSalat.app:../apple-watch/Watch.entitlements"
  "PlugIns/MuslimSalatWidgets.appex:Config/Widgets.entitlements"
  ".:$entitlements"
)
for pair in $bundles; do
  codesign --force --sign - --entitlements ${pair#*:} $archive/Products/Applications/MuslimSalat.app/${pair%:*}
done

options() {
  cat > $out/$1.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>teamID</key><string>H4VP9ZS9FY</string>
<key>signingStyle</key><string>automatic</string>
<key>destination</key><string>$1</string>
</dict></plist>
P
}

options export
xcodebuild -exportArchive -archivePath $archive -exportPath $out/export -exportOptionsPlist $out/export.plist \
  -allowProvisioningUpdates > $out/export.log 2>&1 || { grep error $out/export.log; exit 1 }

# Refuse to upload unless every entitlement survived signing.
unzip -q $out/export/MuslimSalat.ipa -d $out/ipa
for pair in $bundles; do
  signed=$(codesign -d --entitlements - --xml $out/ipa/$app/${pair%:*} 2>/dev/null | plutil -convert json -o - -)
  python3 -I -c '
import json, plistlib, sys
signed = json.loads(sys.argv[1])
want = plistlib.load(open(sys.argv[2], "rb"))
missing = [k for k, v in want.items() if signed.get(k) != v]
sys.exit(f"{sys.argv[3]}: missing {missing}" if missing else 0)
' $signed ${pair#*:} ${pair%:*}
done
echo "entitlements ok in all ${#bundles} bundles (build $build)"

[[ $3 == --upload ]] || exit 0
options upload
xcodebuild -exportArchive -archivePath $archive -exportPath $out/uploaded -exportOptionsPlist $out/upload.plist \
  -allowProvisioningUpdates > $out/upload.log 2>&1 || { grep error $out/upload.log; exit 1 }
grep "Upload succeeded" $out/upload.log
