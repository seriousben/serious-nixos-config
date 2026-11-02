# serious-nixos-config

Nix home-manager configuration for macOS.

## Pi Agent Harness

This repo manages only the pi runtime: settings, extensions, and subagents,
under `home-manager/user/files/agents/pi/`. When adding, removing, or modifying
those, update `home-manager/user/files/agents/pi/README.md` to keep the tables
in sync.

Skills and the global `AGENTS.md` are owned by
[serious-agent-config](https://github.com/seriousben/serious-agent-config), not
this repo. Do not add them here.
