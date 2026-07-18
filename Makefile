APP      = HUD.app
BINARY   = .build/release/HUD
CONTENTS = $(APP)/Contents

.PHONY: build app run install icon clean

build:
	swift build -c release

icon: Icon.icns

Icon.icns: scripts/makeicon.swift
	swift scripts/makeicon.swift
	iconutil -c icns Icon.iconset -o Icon.icns
	rm -rf Icon.iconset

app: build Icon.icns
	rm -rf $(APP)
	mkdir -p $(CONTENTS)/MacOS $(CONTENTS)/Resources
	cp $(BINARY) $(CONTENTS)/MacOS/HUD
	cp Info.plist $(CONTENTS)/Info.plist
	cp Icon.icns $(CONTENTS)/Resources/Icon.icns
	codesign --force --sign - $(APP)

run: app
	open $(APP)

install: app
	rm -rf /Applications/$(APP)
	cp -R $(APP) /Applications/
	open /Applications/$(APP)

clean:
	rm -rf .build $(APP)
