# Config
PROJECT_NAME := C3AndroidDemo
TARGET_ARCH := aarch64
SDK_VERSION := 35
BUILD_DIR := build
APK_DIR := $(BUILD_DIR)/apk

# Keystore
KEYSTORE_PATH ?= android/debug.jks
KEYSTORE_PASS ?=

ifeq ($(TARGET_ARCH),aarch64)
	TARGET_ARCH_DIR=arm64-v8a
endif
LIB_DIR := $(BUILD_DIR)/lib/$(TARGET_ARCH_DIR)
RES_DIR := android/res
MANIFEST := android/AndroidManifest.xml

# Toolchain configuration
NDK_HOST := linux-aarch64
ANDROID_SDK_HOME ?= $(HOME)/android-sdk
ANDROID_NDK ?= $(HOME)/android-ndk

BUILD_TOOLS := $(shell ls -v $(ANDROID_SDK_HOME)/build-tools | tail -n1)
AAPT := $(ANDROID_SDK_HOME)/build-tools/$(BUILD_TOOLS)/aapt2
ZIP_ALIGN := $(ANDROID_SDK_HOME)/build-tools/$(BUILD_TOOLS)/zipalign
APK_SIGNER := $(ANDROID_SDK_HOME)/build-tools/$(BUILD_TOOLS)/apksigner
ANDROID_JAR := $(ANDROID_SDK_HOME)/platforms/android-$(SDK_VERSION)/android.jar

# Default target
all: build_native compile_resources link_apk embed_libcpp_shared embed_libs zipalign sign

# Build native code
build_native:
	c3c build --target android-$(TARGET_ARCH) \
		-L $(ANDROID_NDK)/toolchains/llvm/prebuilt/$(NDK_HOST)/sysroot/usr/lib/$(TARGET_ARCH)-linux-android/

# Compile resources
compile_resources:
	mkdir -p $(APK_DIR)
	$(AAPT) compile -o $(APK_DIR)/resources.zip --dir $(RES_DIR)

# Link APK
link_apk: compile_resources
	$(AAPT) link -o $(APK_DIR)/$(PROJECT_NAME).apk \
		$(APK_DIR)/resources.zip \
		--manifest $(MANIFEST) \
		-I $(ANDROID_JAR)

# Copy libc++_shared.so to the APK
# Works on NDK r29
embed_libcpp_shared: link_apk
	mkdir -p $(LIB_DIR)
	cp $(ANDROID_NDK)/toolchains/llvm/prebuilt/$(NDK_HOST)/sysroot/usr/lib/$(TARGET_ARCH)-linux-android/libc++_shared.so $(LIB_DIR)/

# Copy and embed native libs
embed_libs: embed_libcpp_shared
	cp $(BUILD_DIR)/$(PROJECT_NAME).so $(LIB_DIR)/lib$(PROJECT_NAME).so
	cd $(BUILD_DIR) && zip -ur apk/$(PROJECT_NAME).apk lib/ && cd ..

# Zipalign
zipalign: embed_libs
	$(ZIP_ALIGN) -p -f -v 4 $(APK_DIR)/$(PROJECT_NAME).apk $(APK_DIR)/$(PROJECT_NAME)_aligned.apk

# Sign APK
sign: zipalign
	$(APK_SIGNER) sign --ks $(KEYSTORE_PATH) --ks-pass pass:$(KEYSTORE_PASS) \
		--out $(APK_DIR)/signed.apk $(APK_DIR)/$(PROJECT_NAME)_aligned.apk

# Install (optional)
install: sign
	adb install -r $(APK_DIR)/signed.apk

.PHONY: all build_native compile_resources link_apk embed_libs zipalign sign install


run: build_native
	am start -n com.cn.cnloader/.LoaderActivity --es libPath content://com.termux.documents/document/%2Fdata%2Fdata%2Fcom.termux%2Ffiles%2Fhome%2FC3AndroidDemo%2Fbuild%2FC3AndroidDemo.so