{
  pkgs,
  pkgs-unstable,
  inputs,
  user,
  ...
}:
let
  # LLM/AI CLI tools from numtide/llm-agents.nix (daily updates, binary cache)
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  environment.systemPackages =
    (with pkgs; [
      vim

      # gnu all the things
      coreutils
      gnused
      gnugrep
      findutils
      moreutils

      # git
      git
      gitleaks
      openssh
      gnupg

      # nix development
      nixd
      nixfmt
      statix
      deadnix

      # development
      just
      mage
      direnv
      _1password-cli
      awscli2
      google-cloud-sdk
      cmake
      # ngrok

      # general utils
      ripgrep
      jq
      wget
      curl
      yq-go
      envsubst
      mysides
      dockutil

      # rust
      rustup

      # node
      nodejs_26
      pnpm

      # python
      pipx
      uv

    ])
    ++ [
      # LLM/AI CLI tools from numtide/llm-agents.nix
      llmAgents.pi
      llmAgents.claude-code
    ]
    ++ (with pkgs-unstable; [
      postgresql
      k6
      terraform

      # kubernetes
      helmfile
      # helm 4.x (stable lock still on 3.x)
      kubernetes-helm

      # go
      go
    ]);

  nix = {
    enable = false;
  };

  # homebrew
  nix-homebrew = {
    inherit user;
    enable = true;
    taps = {
      "homebrew/core" = inputs.homebrew-core;
      "homebrew/cask" = inputs.homebrew-cask;
      "homebrew/bundle" = inputs.homebrew-bundle;
      "tilt-dev/homebrew-tap" = inputs.tilt-dev-tap;
      "seriousben/homebrew-tiltbar" = inputs.tiltbar-tap;
      "stainless-api/homebrew-tap" = inputs.stainless-api-tap;
      "keycardai/homebrew-tap" = inputs.keycard-tap;
      "manaflow-ai/homebrew-cmux" = inputs.manaflow-cmux-tap;

    };
    mutableTaps = true;
    autoMigrate = true;
  };
  homebrew = {
    enable = true;

    # https://daiderd.com/nix-darwin/manual/index.html#opt-homebrew.onActivation.cleanup
    onActivation = {
      upgrade = true;
      cleanup = "zap";
    };

    global.brewfile = true;

    taps = [
      "keycardai/tap"
      "stainless-api/tap"
      "manaflow-ai/cmux"
    ];

    masApps = {
      "Xcode" = 497799835;
    };

    brews = [
      "azure-cli"
      "gh"
      "k3d"
      "tilt-dev/tap/tilt"
      "kubernetes-cli"
      "pulumi"
      "seriousben/tiltbar/tiltbar"
    ];
    casks = [
      "keycardai/tap/keycard"
      "1password"
      "discord"
      "firefox@developer-edition"
      "google-chrome@dev"
      "monodraw"
      "alfred"
      "visual-studio-code@insiders"
      "cursor"
      "rectangle"
      "ghostty"
      "tidal"
      "slack"
      "zoom"

      # LLM
      "claude"
      "devin-desktop@next"

      # Work
      "granola"
      "loom"
      "linear"

      # office setup
      "shureplus-motiv"
      "elgato-control-center"

      # Stainless API
      "stainless-api/tap/stl"

      # networking
      "tailscale-app"

      # docker / k8s
      "orbstack"

      # manaflow
      "manaflow-ai/cmux/cmux"
    ];

    # Homebrew 6.0 requires non-official taps to be explicitly trusted before
    # their Ruby is evaluated, otherwise `brew bundle` refuses to load their
    # formulae and casks. The nix-darwin homebrew module has no `trusted`
    # option yet, so inject `trusted: true` tap entries via extraConfig. These
    # are appended to the generated Brewfile (duplicate tap lines are harmless).
    extraConfig = ''
      tap "tilt-dev/tap", trusted: true
      tap "seriousben/tiltbar", trusted: true
      tap "keycardai/tap", trusted: true
      tap "stainless-api/tap", trusted: true
      tap "manaflow-ai/cmux", trusted: true
    '';
  };
  #services.nix-daemon.enable = true;

  imports = [
    ./system-defaults.nix
    ./nix-maintenance.nix
  ];

  programs.zsh.enable = true;
  programs.fish.enable = true;
  environment.shells = [
    pkgs.zsh
    pkgs.bash
    pkgs.fish
  ];

  # Darwin User setup
  users.users.${user} = {
    home = "/Users/${user}";
    isHidden = false;
  };

}
