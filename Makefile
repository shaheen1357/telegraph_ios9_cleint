# tg-ios9 — a thin Telegram client for the jailbroken iPad 2 (armv7 / iOS 9),
# Objective-C + UIKit, built with Theos. It speaks plain token-gated JSON to the
# tg-relay (Telethon on the server does the MTProto); the device just browses
# channels, downloads a file, and plays it locally.
#
# Everything under src/ is compiled; every src subdir is an include path so
# headers resolve wherever they live. Paths are RELATIVE (Theos resolves _FILES
# against the project dir; absolute paths from $(PWD) can confuse it).

TARGET := iphone:clang:latest:9.0
ARCHS := armv7

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = Telegraph

Telegraph_FILES = main.m $(shell find src -name '*.m')
Telegraph_FRAMEWORKS = UIKit CoreGraphics QuartzCore Foundation AVFoundation AVKit CoreMedia
Telegraph_CFLAGS = -fobjc-arc $(addprefix -I,$(shell find src -type d))

include $(THEOS_MAKE_PATH)/application.mk
