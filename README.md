# serious-nixos-config

## Usage

### Update dependencies
```
make update
```

Runs `nix flake update`, warns when a newer NixOS release exists, then runs
`make check`. A formatting or lint failure fails the target.

### Apply changes
```
darwin-rebuild switch --flake
```

### Check formatting and lints
```
make check   # fail on drift, change nothing
make fmt     # rewrite files in place
```

`check` runs `nixfmt --check`, `statix check`, and `deadnix --fail` over every
tracked `.nix` file. All three tools ship in the system profile.

## Roadmap

- ✅ Use flakes instead of niv for everything
- Split large darwin/default.nix system defaults into logical modules
- Optimize fish shell path management with nix-darwin built-ins

## References
- https://nix-community.github.io/home-manager/options.xhtml
- https://daiderd.com/nix-darwin/manual/index.html
- https://direnv.net/man/direnv-stdlib.1.html

## Inspiration
- https://github.com/mitchellh/nixos-config
- https://github.com/cullenmcdermott/nix-config
- https://github.com/MatthiasBenaets/nix-config
- https://github.com/tscolari/nixfiles
