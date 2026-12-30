SDK := $(shell xcrun --sdk iphoneos --show-sdk-path)
CC := $(shell xcrun --sdk iphoneos --find clang)
MIN_IOS := 15.0
OUTPUT := LCAdaptiveIcons.dylib
SOURCE := Sources/LCAdaptiveIcons.m

all: $(OUTPUT)

$(OUTPUT): $(SOURCE)
	$(CC) -target arm64-apple-ios$(MIN_IOS) \
		-isysroot $(SDK) \
		-dynamiclib \
		-fobjc-arc \
		-O2 -Wall -Wextra \
		-framework UIKit -framework Foundation -framework CoreGraphics \
		-install_name @rpath/$(OUTPUT) \
		-o $@ $< 2>build.log || { cat build.log; echo "::error::$$(grep -m 8 -E 'error:|Undefined|ld:|_OBJC|_objc|referenced from' build.log | tr '\n' ' ')"; exit 1; }

	# Ad-hoc sign so the dylib is well-formed. LiveContainer re-signs
	# add-ons with your certificate when you install them anyway.
	codesign --force --sign - --timestamp=none $@

clean:
	rm -f $(OUTPUT)

.PHONY: all clean
