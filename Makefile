ALL_HOSTS := $(shell nix eval --raw .\#nixosConfigurations --apply 'x: let n = builtins.attrNames x; in builtins.concatStringsSep " " n')
UPDATE_HOSTS := $(filter-out hermes pankration zeus $(if $(XENOI),,xenoi),$(ALL_HOSTS))
BUILD_HOSTS := $(filter-out zeus,$(ALL_HOSTS))

UPDATE_TARGETS := $(addsuffix -update,$(UPDATE_HOSTS))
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


BUILD_TARGETS := $(addsuffix -build,$(BUILD_HOSTS))

.PHONY: build $(BUILD_TARGETS)

build: $(BUILD_TARGETS)

$(BUILD_TARGETS): %-build: flake-update
	nh os build -H $* -o ./results/result-$* -d never

netboot:
	nix flake update --commit-lock-file
	nom build .#netboot-hera -o ./results/result-hera-netboot
	nix copy --to ssh-ng://zeus ./results/result-hera-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-hera-netboot)" --add-root /srv/tftp/hera --indirect

	nom build .#netboot-hermes -o ./results/result-hermes-netboot
	nix copy --to ssh-ng://zeus ./results/result-hermes-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-hermes-netboot)" --add-root /srv/tftp/hermes --indirect

	nom build .#netboot-pankration -o ./results/result-pankration-netboot
	nix copy --to ssh-ng://zeus ./results/result-pankration-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-pankration-netboot)" --add-root /srv/tftp/pankration --indirect

	nom build .#netboot-poseidon -o ./results/result-poseidon-netboot
	nix copy --to ssh-ng://zeus ./results/result-poseidon-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-poseidon-netboot)" --add-root /srv/tftp/poseidon --indirect

	nom build .#netboot-xenoi -o ./results/result-xenoi-netboot
	nix copy --to ssh-ng://zeus ./results/result-xenoi-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-xenoi-netboot)" --add-root /srv/tftp/xenoi --indirect

	nom build .#netboot-zeus -o ./results/result-zeus-netboot
	nix copy --to ssh-ng://zeus ./results/result-zeus-netboot --no-check-sigs
	ssh zeus nix-store --realise "$$(readlink -f ./results/result-zeus-netboot)" --add-root /srv/tftp/zeus --indirect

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
