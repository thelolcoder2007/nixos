ALL_HOSTS := $(shell nix eval --raw .\#nixosConfigurations --apply 'x: let n = builtins.attrNames x; in builtins.concatStringsSep " " n')
UPDATE_HOSTS := $(filter-out hermes pankration zeus $(if $(XENOI),,xenoi),$(ALL_HOSTS))
BUILD_HOSTS := $(filter-out zeus,$(ALL_HOSTS))

UPDATE_TARGETS := $(addsuffix -update,$(UPDATE_HOSTS))
PULL_TARGETS := $(addsuffix -pull,$(UPDATE_HOSTS))

.PHONY: update $(UPDATE_TARGETS)

update: $(UPDATE_TARGETS)

$(UPDATE_TARGETS): %-update: flake-update
	nh os switch -u --commit-lock-file --target-host $* -H $* -o ./results/result-$* --use-substitutes


pull: $(PULL_TARGETS)
push:
	git push

$(PULL_TARGETS): %-pull: push
	ssh $* "git -C /etc/nixos/nixos pull"


BUILD_TARGETS := $(addsuffix -build,$(BUILD_HOSTS))

.PHONY: build $(BUILD_TARGETS)

build: $(BUILD_TARGETS)

$(BUILD_TARGETS): %-build: flake-update
	nh os build -H $* -o ./results/result-$* -d never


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
