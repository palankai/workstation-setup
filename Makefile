.DEFAULT_GOAL := build
.PHONY: build

build: initial-setup.sh ubuntu-setup.sh

# The first setup scripts, one file each so curl can fetch them
initial-setup.sh: _config.sh _setup_functions.sh _setup_macos.sh Makefile
	$(call generate,/bin/sh)

ubuntu-setup.sh: _config.sh _setup_functions.sh _setup_ubuntu.sh Makefile
	$(call generate,/bin/bash)

# Joins the prerequisites, except the Makefile, and calls initial_setup
define generate
	@{ \
		echo "#!$(1)"; \
		echo ""; \
		echo "#################################################################"; \
		echo "##                                                             ##"; \
		echo "##           DO NOT EDIT BY HAND - GENERATED FILE              ##"; \
		echo "##                                                             ##"; \
		echo "#################################################################"; \
		echo ""; \
		for part in $(filter %.sh,$^); do cat $$part; echo ""; done; \
		echo "initial_setup"; \
	} > $@
	@echo "$@"
endef
