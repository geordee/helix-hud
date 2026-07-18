# Deploying HUD

## Local build & install (the usual path)

```sh
make app        # compile release + assemble HUD.app + ad-hoc sign
make install    # make app, copy to /Applications, launch
make run        # make app, launch from the project dir (testing)
make clean      # remove .build/ and HUD.app
```

What `make app` does, in order:

1. `swift build -c release` — compiles the binary to `.build/release/HUD`
2. Generates `Icon.icns` if missing or if `scripts/makeicon.swift` changed
   (renders the SF Symbol tile at all ten sizes, converts with `iconutil`)
3. Assembles the bundle:
   - `HUD.app/Contents/MacOS/HUD` — the binary
   - `HUD.app/Contents/Info.plist` — includes `LSUIElement` (menubar-only)
     and `CFBundleIconFile`
   - `HUD.app/Contents/Resources/Icon.icns` — the app icon
4. `codesign --force --sign - HUD.app` — ad-hoc signature

Signing is automatic: the bundle is rebuilt from scratch and re-signed on
every `make app`, so content changes (new icon, new binary) never leave a
stale signature. Verify with:

```sh
codesign --verify --deep --strict HUD.app && echo OK
```

### Launch at login

System Settings → General → Login Items → add `/Applications/HUD.app`.

### Finder shows the old/generic icon

Finder caches icons by path. `make install` (fresh copy) or relaunching
Finder clears it.

## Distributing to other Macs

Ad-hoc signed apps are blocked by Gatekeeper on other machines (right-click →
Open bypasses it, but that's a poor experience). Proper distribution needs an
Apple Developer ID ($99/yr):

```sh
# 0. List the signing identities in your keychain — copy the exact
#    "Developer ID Application: ..." string for the next step
security find-identity -p codesigning -v

# 1. Sign with hardened runtime using your Developer ID certificate
codesign --force --options runtime \
  --sign "Developer ID Application: Your Name (TEAMID)" HUD.app

# 2. One-time: store notarization credentials as a keychain profile.
#    Prompts only for an app-specific password
#    (create one at https://account.apple.com → App-Specific Passwords).
xcrun notarytool store-credentials PROFILEID \
  --apple-id "APPLEID" --team-id "TEAMID"

# 3. Zip and submit for notarization
ditto -c -k --keepParent HUD.app HUD.zip
xcrun notarytool submit HUD.zip --keychain-profile PROFILEID --wait

# 4. Staple the notarization ticket to the app itself
xcrun stapler staple HUD.app

# 5. The upload zip is now disposable — it contains the pre-stapling copy
rm HUD.zip

# 6. Ship a fresh zip of the *stapled* app (works offline on first launch)
ditto -c -k --keepParent HUD.app HUD-dist.zip
```

Notes:

- The notarization ticket is tied to the exact signature — any change to the
  bundle contents means re-signing **and** re-notarizing.
- Never ship the upload zip from step 3: it holds the un-stapled app, which
  requires the recipient to be online for Gatekeeper's first-launch check.
- The keychain profile (`PROFILEID`) persists — `store-credentials` is only
  needed once per machine, or when the app-specific password is revoked.
