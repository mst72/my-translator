SHELL := /bin/bash

.PHONY: build run test-regression smoke release-check release-checklist

XCODEBUILD_CMD = xcodebuild \
	-project MyTranslate.xcodeproj \
	-scheme MyTranslate \
	-configuration Debug \
	-derivedDataPath build \
	-clonedSourcePackagesDirPath build/SourcePackages

build:
	$(XCODEBUILD_CMD) build

run: build
	open build/Build/Products/Debug/MyTranslate.app

test-regression:
	swift test --package-path tests/regression

smoke:
	./scripts/smoke_providers.sh

release-check: build test-regression smoke

release-checklist:
	@cat docs/release-checklist.md
