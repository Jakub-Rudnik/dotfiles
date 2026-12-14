# Dotfiles are managed with GNU Stow: every top-level directory is a package
# that mirrors $HOME (e.g. hypr/.config/hypr/* -> ~/.config/hypr/*).

TARGET   ?= $(HOME)
PACKAGES ?= $(patsubst %/,%,$(wildcard */))
STOW     := stow --dir=$(CURDIR) --target=$(TARGET)

DEPS := stow hyprland hyprlock hyprpaper hypridle hyprpolkitagent hyprlauncher \
        quickshell pipewire pipewire-jack wireplumber realtime-privileges \
        python brightnessctl meson ninja glm
# From the AUR (yay -S ...): on-screen keyboard used in tablet mode.
AUR_DEPS := wvkbd

# Hyprgrass (touchscreen gestures) is built from source at the commit its
# hyprpm.toml pins for the running Hyprland. Rebuild after Hyprland updates.
HYPRGRASS_REPO := https://github.com/horriblename/hyprgrass
HYPRGRASS_DIR  := $(HOME)/.local/share/hyprgrass

.DEFAULT_GOAL := help
.PHONY: help install uninstall check deps reload hyprgrass

help: ## Show this help
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*## "} {printf "  \033[1m%-10s\033[0m %s\n", $$1, $$2}'
	@echo
	@echo "  Packages: $(PACKAGES)"
	@echo "  Single package: make install PACKAGES=hypr"

install: ## Link packages into $HOME (restow, picks up newly added files)
	$(STOW) -v --restow $(PACKAGES)

uninstall: ## Remove the package symlinks from $HOME
	$(STOW) -v --delete $(PACKAGES)

check: ## Dry run: show what install would change and any conflicts
	$(STOW) -n -v --restow $(PACKAGES)

deps: ## Install required packages with pacman (and AUR ones with yay)
	sudo pacman -S --needed $(DEPS)
	yay -S --needed $(AUR_DEPS)

# glm only ships a CMake config; a stub .pc lets meson find the headers
# without CMake.
hyprgrass: ## Build the hyprgrass plugin for the running Hyprland
	@test -d $(HYPRGRASS_DIR)/src || git clone $(HYPRGRASS_REPO) $(HYPRGRASS_DIR)/src
	git -C $(HYPRGRASS_DIR)/src fetch --quiet origin
	@hl=$$(hyprctl version -j | python3 -c 'import json,sys; print(json.load(sys.stdin)["commit"])'); \
	pin=$$(git -C $(HYPRGRASS_DIR)/src show origin/HEAD:hyprpm.toml | \
		grep -oE "\"$$hl\", *\"[0-9a-f]+\"" | grep -oE '[0-9a-f]{40}' | tail -1); \
	test -n "$$pin" || { echo "No hyprgrass pin for Hyprland $$hl"; exit 1; }; \
	echo "Hyprland $$hl -> hyprgrass $$pin"; \
	git -C $(HYPRGRASS_DIR)/src -c advice.detachedHead=false checkout --quiet $$pin
	git -C $(HYPRGRASS_DIR)/src submodule update --init --quiet
	@mkdir -p $(HYPRGRASS_DIR)/pkgconfig
	@printf 'Name: glm\nDescription: OpenGL Mathematics (header-only)\nVersion: 1\nCflags: -I/usr/include\n' \
		> $(HYPRGRASS_DIR)/pkgconfig/glm.pc
	cd $(HYPRGRASS_DIR)/src && PKG_CONFIG_PATH=$(HYPRGRASS_DIR)/pkgconfig \
		meson setup --reconfigure build -Dbuildtype=release >/dev/null
	ninja -C $(HYPRGRASS_DIR)/src/build
	install -m755 $(HYPRGRASS_DIR)/src/build/src/libhyprgrass.so $(HYPRGRASS_DIR)/libhyprgrass.so
	@echo "Built; restart Hyprland (or: hyprctl plugin load $(HYPRGRASS_DIR)/libhyprgrass.so)"

reload: ## Reload Hyprland and restart hyprpaper
	hyprctl reload
	-pkill -x hyprpaper
	setsid -f hyprpaper >/dev/null 2>&1
