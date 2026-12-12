.SILENT: update push pull sops
.PHONY: update push pull build iso sops

update:
ifdef XENOI
	nh os switch -u --commit-lock-file --target-host xenoi -H "xenoi" -o ./results/result-xenoi --use-substitutes
	nh os switch --target-host zeus -H "zeus" -o ./results/result-zeus --use-substitutes
else
	nh os switch -u --commit-lock-file --target-host zeus -H zeus -o ./results/result-zeus --use-substitutes
endif
	nh os switch --target-host poseidon -H "poseidon" -o ./results/result-poseidon --use-substitutes
	nh os switch --target-host hera -H "hera" -o ./results/result-hera --use-substitutes
	${MAKE} push

pull push:
	echo -n "Local: "
	git push
ifdef XENOI
	echo -n "Xenoi: "
	ssh xenoi "git -C /etc/nixos/nixos pull"
endif
	echo -n "Hera: "
	ssh hera "git -C /etc/nixos/nixos pull"
	echo -n "Poseidon: "
	ssh poseidon "git -C /etc/nixos/nixos pull"
	echo -n "Zeus: "
	ssh zeus "git -C /etc/nixos/nixos pull"

build:
	nix flake update --commit-lock-file
	nh os build -H hera -d never -o ./results/result-hera
	nh os build -H hermes -d never -o ./results/result-hermes
	nh os build -H pankration -d never -o ./results/result-pankration
	nh os build -H poseidon -d never -o ./results/result-poseidon
	nh os build -H xenoi -d never -o ./results/result-xenoi
	nh os build -H zeus -d never -o ./results/result-zeus

iso:
	nix flake update --commit-lock-file
	nh os build-image --image-variant iso -H hera -d never -o ./results/result-iso-hera
	nh os build-image --image-variant iso -H hermes -d never -o ./results/result-iso-hermes
	nh os build-image --image-variant iso -H pankration -d never -o ./results/result-iso-pankration
	nh os build-image --image-variant iso -H poseidon -d never -o ./results/result-iso-poseidon
	nh os build-image --image-variant iso -H xenoi -d never -o ./results/result-iso-xenoi
	nh os build-image --image-variant iso -H zeus -d never -o ./results/result-iso-zeus

SOPS_FILES_YAML != find -type f -name "*.yml"
SOPS_FILES_SOPS != find -type f -name "*.sops"
SOPS_FILES := $(SOPS_FILES_YAML) $(SOPS_FILES_SOPS)

sops:
	sops updatekeys --input-type yaml $(SOPS_FILES)

sops-rotate:
	for file in $(SOPS_FILES); do \
		sops rotate --input-type yaml -i $$file; \
	done
