.PHONY: apply update check fmt

apply:
	sudo $$(which darwin-rebuild) switch --flake .#seriousben-mbp

# Update every input, then fail if the tree drifted from nixfmt/nix-darwin style.
update:
	nix flake update
	@./scripts/check-nixpkgs-release.sh
	@$(MAKE) check

# Gate on formatting and lints. `update` calls this too.
check:
	./scripts/format-nix.sh --check
	statix check .
	git ls-files -z '*.nix' | xargs -0 deadnix --fail

# Rewrite files in place.
fmt:
	./scripts/format-nix.sh
