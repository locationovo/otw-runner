SHELL := /bin/bash

HAVE_XCRUN := $(shell command -v xcrun >/dev/null 2>&1 && echo 1 || echo 0)
HAVE_LDID  := $(shell command -v ldid  >/dev/null 2>&1 && echo 1 || echo 0)
HAVE_ZIP   := $(shell command -v zip   >/dev/null 2>&1 && echo 1 || echo 0)

SAMEBOY_DIR := SameBoy
SAMEBOY_REPO := https://github.com/LIJI32/SameBoy.git

ifeq ($(wildcard $(SAMEBOY_DIR)/Core),)
  $(info Cloning SameBoy into $(SAMEBOY_DIR) ...)
  $(shell git clone --depth 1 $(SAMEBOY_REPO) $(SAMEBOY_DIR) >&2)
endif
APP_NAME    := OTWRunner
BUNDLE_ID   := io.github.locationovo.otw-runner
BUILD_DIR   := build
STAGE_DIR   := $(BUILD_DIR)/stage
APP_DIR     := $(STAGE_DIR)/Payload/$(APP_NAME).app
IPA_NAME    := OTW-Runner@$(BUNDLE_ID).ipa

WITH_ROM    ?= 0
ROM_SRC     := rom/of-the-world.gbc

ARCH    := arm64
MIN_IOS ?= 14.0
TARGET  := arm64-apple-ios$(MIN_IOS)

ifeq ($(HAVE_XCRUN),1)
  SDK       := $(shell xcrun --sdk iphoneos --show-sdk-path)
  HOST_KIND := macos
else
  JBROOT_DIR := $(shell find /var/containers/Bundle/Application/ /var/mobile/ -maxdepth 1 -name '.jbroot-*' -print -quit 2>/dev/null)
  SDK ?= $(JBROOT_DIR)/usr/share/SDKs/iPhoneOS.sdk
  ifeq ($(wildcard $(SDK)/SDKSettings.plist),)
    $(error iPhoneOS SDK not found. Set SDK=<path>)
  endif
  HOST_KIND := ios
endif

CC := clang
LD := clang

CFLAGS  := -isysroot $(SDK) -target $(TARGET) -fobjc-arc -O2 \
           -I$(SAMEBOY_DIR) -I$(SAMEBOY_DIR)/Core \
           -DGB_INTERNAL=0 -DGB_VERSION=\"1.0.0\" -D_GNU_SOURCE

LDFLAGS := -isysroot $(SDK) -target $(TARGET) \
           -framework UIKit -framework QuartzCore -framework Foundation \
           -framework CoreGraphics -framework AVFoundation -framework AudioToolbox \
           -framework WebKit

SAMEBOY_SRC := $(wildcard $(SAMEBOY_DIR)/Core/*.c)
SAMEBOY_OBJ := $(patsubst $(SAMEBOY_DIR)/Core/%.c,$(BUILD_DIR)/sameboy/%.o,$(SAMEBOY_SRC))
IOS_SRC     := $(wildcard iOS/*.m)
IOS_OBJ     := $(patsubst iOS/%.m,$(BUILD_DIR)/ios/%.o,$(IOS_SRC))

.PHONY: all ios-ipa clean sameboy-check rom-check sign

all: ios-ipa

sameboy-check:
	@if [ ! -d "$(SAMEBOY_DIR)/Core" ]; then \
		echo "ERROR: SameBoy missing at $(SAMEBOY_DIR)"; exit 1; \
	fi

rom-check:
	@if [ "$(WITH_ROM)" = "1" ] && [ ! -f "$(ROM_SRC)" ]; then \
		echo "ERROR: WITH_ROM=1 but $(ROM_SRC) missing."; exit 1; \
	fi

$(BUILD_DIR)/sameboy/%.o: $(SAMEBOY_DIR)/Core/%.c | sameboy-check
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/ios/%.o: iOS/%.m | sameboy-check
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@

$(APP_DIR)/$(APP_NAME): $(SAMEBOY_OBJ) $(IOS_OBJ)
	@mkdir -p $(APP_DIR)
	$(LD) $^ $(LDFLAGS) -o $@

$(APP_DIR)/Info.plist: iOS/Info.plist
	@mkdir -p $(APP_DIR); cp $< $@

$(APP_DIR)/THIRD_PARTY_NOTICES.txt: THIRD_PARTY_NOTICES.txt
	@mkdir -p $(APP_DIR); cp $< $@

$(APP_DIR)/controls.html: iOS/controls.html
	@mkdir -p $(APP_DIR); cp $< $@

ICON_FILES := AppIcon60x60@2x.png AppIcon60x60@3x.png
ICON_TARGETS := $(addprefix $(APP_DIR)/,$(ICON_FILES))

$(APP_DIR)/%.png: iOS/%.png
	@mkdir -p $(APP_DIR); cp $< $@

ifeq ($(WITH_ROM),1)
ROM_TARGET := $(APP_DIR)/of-the-world.gbc
$(ROM_TARGET): $(ROM_SRC)
	@mkdir -p $(APP_DIR); cp $< $@
endif

ifeq ($(HAVE_LDID),1)
sign: $(APP_DIR)/$(APP_NAME)
	@echo "  SIGN   ldid -S"
	@ldid -S $(APP_DIR)/$(APP_NAME)
else
sign: $(APP_DIR)/$(APP_NAME)
	@echo "  SIGN   skipped (ldid not found; Sideloadly/AltStore will re-sign)"
endif

ios-ipa: rom-check $(APP_DIR)/$(APP_NAME) $(APP_DIR)/Info.plist \
         $(APP_DIR)/THIRD_PARTY_NOTICES.txt $(APP_DIR)/controls.html \
         $(ICON_TARGETS) $(ROM_TARGET) sign
	@if [ "$(HAVE_ZIP)" = "1" ]; then \
		rm -f $(BUILD_DIR)/$(IPA_NAME); \
		cd $(STAGE_DIR) && zip -qr ../$(IPA_NAME) Payload; \
	else \
		echo "ERROR: zip not found. On iOS: apt install zip"; exit 1; \
	fi
	@echo ""
	@echo "Host:    $(HOST_KIND)"
	@echo "SDK:     $(SDK)"
	@echo "Target:  $(TARGET)"
	@echo "Min iOS: $(MIN_IOS)"
	@echo "IPA:     $(BUILD_DIR)/$(IPA_NAME)"
	@if [ "$(WITH_ROM)" = "1" ]; then echo "ROM:     included ($(ROM_SRC))"; else echo "ROM:     not included (import via Documents)"; fi

clean:
	rm -rf $(BUILD_DIR)
