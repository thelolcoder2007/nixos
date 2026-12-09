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

sops:
	sops updatekeys $(SOPS_FILES)

sops-rotate:
	for file in $(SOPS_FILES); do \
		sops rotate -i $$file; \
	done
