# Builds, checks, and installs Shorthand. `make install` is the everyday one: it builds Shorthand.app,
# signs it, puts it in ~/Applications, and restarts it, so Settings → Open at login can keep it running.
# Run `make help` for the rest.

VERSION      ?= 0.1.0
BUNDLE_ID    := io.github.acfriedman.Shorthand
INSTALL_DIR  ?= $(HOME)/Applications
# The first code-signing identity in the keychain, so macOS sees each rebuild as the same app and keeps
# its login item. With none, the app is signed ad hoc and runs on this Mac only.
FOUND_IDENTITY := $(shell security find-identity -v -p codesigning 2>/dev/null | awk 'NR == 1 && NF > 2 { print $$2 }')
SIGN_IDENTITY ?= $(or $(FOUND_IDENTITY),-)

APP          := build/Shorthand.app
BIN_DIR       = $(shell swift build -c release --show-bin-path)
BUILD_NUMBER  = $(shell git rev-list --count HEAD)
TOOLS        := swift run --quiet -c release --package-path BuildTools

.PHONY: help build test lint app install uninstall run clean

help: ## List the targets.
	@awk -F':.*## ' '/^[a-z]+:.*## / { printf "  make %-10s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

build: ## Build everything in debug.
	swift build

test: ## Run the tests.
	swift test

lint: ## Check every file the way the commit hook checks staged ones, and the branch's story.
	swiftlint lint --quiet
	$(TOOLS) swiftlucid --include-tests .
	$(TOOLS) swiftwhy check Sources

app: ## Build and sign build/Shorthand.app.
	swift build -c release --product ShorthandApp
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS
	cp $(BIN_DIR)/ShorthandApp $(APP)/Contents/MacOS/Shorthand
	cp Support/Info.plist $(APP)/Contents/Info.plist
	plutil -replace CFBundleShortVersionString -string $(VERSION) $(APP)/Contents/Info.plist
	plutil -replace CFBundleVersion -string $(BUILD_NUMBER) $(APP)/Contents/Info.plist
	codesign --force --options runtime --sign "$(SIGN_IDENTITY)" $(APP)
	@echo "Built $(APP) $(VERSION) ($(BUILD_NUMBER)), signed by $(SIGN_IDENTITY)"

install: app ## Install the app to ~/Applications and restart it.
	@# Settings saved while the app ran unbundled move to its bundle identifier once.
	@if defaults read ShorthandApp >/dev/null 2>&1 && ! defaults read $(BUNDLE_ID) >/dev/null 2>&1; then \
		defaults export ShorthandApp - | defaults import $(BUNDLE_ID) -; \
		echo "Moved settings from ShorthandApp to $(BUNDLE_ID)"; \
	fi
	@pkill -x Shorthand || true
	@pkill -x ShorthandApp || true
	mkdir -p $(INSTALL_DIR)
	rm -rf $(INSTALL_DIR)/Shorthand.app
	cp -R $(APP) $(INSTALL_DIR)/
	open $(INSTALL_DIR)/Shorthand.app
	@echo "Installed to $(INSTALL_DIR)/Shorthand.app"

uninstall: ## Quit the app and remove it from ~/Applications.
	@pkill -x Shorthand || true
	rm -rf $(INSTALL_DIR)/Shorthand.app

run: ## Run the app from the build folder while developing.
	swift run ShorthandApp

clean: ## Remove build products.
	swift package clean
	rm -rf build
