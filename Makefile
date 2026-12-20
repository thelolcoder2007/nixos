# This is kinda beun but my syntax highlighting fucks itself up if I don't do it this way
# Zeditor's makefile highlighting stops the string syntax highlighting when it encounters a parenthesis (opening or closing) within a string.
# Unfortunately, Nix makes use of a lot of parentheses to apply some functions earlier than others.
# This can also be done with a let binding, as I've done here. This is disgusting, but it works
ALL_HOSTS := $(shell nix eval --raw .\#nixosConfigurations --apply 'x: let n = builtins.attrNames x; in builtins.concatStringsSep " " n')
UPDATE_HOSTS := $(filter-out hermes pankration $(if $(XENOI),,xenoi),$(ALL_HOSTS))
BUILD_HOSTS := $(ALL_HOSTS)
NETBOOT_HOSTS := $(filter-out zeus, $(ALL_HOSTS))
PULL_HOSTS := "zeus"

UPDATE_TARGETS := $(addsuffix -update,$(UPDATE_HOSTS))
BUILD_TARGETS:= $(addsuffix -build,$(UPDATE_HOSTS))
NETBOOT_TARGETS:= $(addsuffix -netboot,$(UPDATE_HOSTS))
PULL_TARGETS := $(addsuffix -pull,$(UPDATE_HOSTS))

.PHONY: update $(UPDATE_TARGETS)

update: $(UPDATE_TARGETS)

$(UPDATE_TARGETS): %-update: flake-update
	nh os switch --target-host $* -H $* -o ./results/result-$* --use-substitutes

pull: $(PULL_TARGETS)
push:
	git push

$(PULL_TARGETS): %-pull: push
	ssh $* "git -C /etc/nixos/nixos pull"


.PHONY: build $(BUILD_TARGETS)

build: $(BUILD_TARGETS)

$(BUILD_TARGETS): %-build: flake-update
	nh os build -H $* -o ./results/result-$* -d never

.PHONY: netboot $(NETBOOT_TARGETS)

netboot: $(NETBOOT_TARGETS)

$(NETBOOT_TARGETS): %-netboot: flake-update
	nom build .\#netboot-$* -o ./results/result-$*-netboot
	nix copy --to ssh-ng://zeus ./results/result-$*-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-$*-netboot)" --add-root /srv/tftp/$* --indirect

SOPS_FILES_YAML != find -type f -name "*.yml"
SOPS_FILES_SOPS != find -type f -name "*.sops"
SOPS_FILES := $(SOPS_FILES_YAML) $(SOPS_FILES_SOPS)

.PHONY: sops sops-rotate flake-update

sops:
	sops updatekeys --input-type yaml $(SOPS_FILES)

sops-rotate:
	for file in $(SOPS_FILES); do \
		sops rotate --input-type yaml -i $$file; \
	done

flake-update:
	nix flake update --commit-lock-file
