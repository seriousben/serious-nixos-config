{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  cfg = config.seriousben.user;

  repoPath = "${config.home.homeDirectory}/src/seriousben/serious-nixos-config";

  # Build git hooks directory in the nix store (read-only)
  gitHooksDir = pkgs.runCommand "git-hooks" { } ''
    mkdir -p $out
    cp ${./files/config/git-hooks/pre-commit} $out/pre-commit
    chmod +x $out/pre-commit
  '';
in
{
  options.seriousben.user = {
    git = {
      gpgSign = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Enable GPG commit signing. When false, signing.signByDefault
          and signing.key are omitted.
        '';
      };

      sshRewrite = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Rewrite GitHub HTTPS URLs to SSH. When false, the
          url."git@github.com:".insteadOf block is omitted so
          HTTPS works without SSH keys.
        '';
      };
    };

    nix = {
      includeAccessTokens = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Include nix-access-tokens.conf in nix.conf. When false,
          the !include line is omitted to avoid errors when the
          file does not exist.
        '';
      };
    };
  };

  config = lib.mkMerge [
    # ── Core (always applied) ──────────────────────────────────────────
    {
      home = {
        enableNixpkgsReleaseCheck = false;
        sessionVariables = {
          LANG = "en_US.UTF-8";
          LC_CTYPE = "en_US.UTF-8";
          LC_ALL = "en_US.UTF-8";
          SERIOUS_NIXOS_CONFIG_PATH = repoPath;
        };
        stateVersion = "23.11";
      };

      xdg = {
        enable = true;
        cacheHome = "${config.home.homeDirectory}/.cache";
        configHome = "${config.home.homeDirectory}/.config";
      };

      # Gitleaks global config
      xdg.configFile."gitleaks/.gitleaks.toml".source = ./files/config/gitleaks/.gitleaks.toml;

      # Global git hooks (read-only in nix store)
      xdg.configFile."git/hooks".source = gitHooksDir;

      # Ghostty config - only on macOS
      xdg.configFile."ghostty/config" = lib.mkIf pkgs.stdenv.isDarwin {
        text = ''
          command = /etc/profiles/per-user/${config.home.username}/bin/fish
          theme = Catppuccin Frappe
          macos-option-as-alt = true
        '';
      };

      programs = {
        direnv = {
          enable = true;
          nix-direnv.enable = true;
          stdlib = ''
            layout_poetry() {
              if ! direnv_load poetry run direnv dump; then
                log_error "failed to enter Poetry env, do you need 'poetry install'?"
                return 2
              fi
            }
          '';
        };

        fish = {
          enable = true;
          plugins = [
            {
              name = "z";
              src = inputs.fish-z;
            }
            {
              name = "theme-bobthefish";
              src = inputs.theme-bobthefish;
            }
          ];

          interactiveShellInit = lib.strings.concatStrings (
            lib.strings.intersperse "\n" [
              (builtins.readFile ./files/config/config.fish)
              "set -g SHELL ${pkgs.fish}/bin/fish"
            ]
          );

          functions = {
            command_stress_test = {
              body = builtins.readFile ./files/config/command_stress_test.fish;
              description = "Stress test a command by running it multiple times.";
            };
          };

          shellAliases = {
            mage = "go run mage.go --";
          };

          # macOS-specific: Fix PATH re-ordered by path_helper
          loginShellInit = lib.mkIf pkgs.stdenv.isDarwin (
            let
              profiles = [
                "/etc/profiles/per-user/$USER"
                "$HOME/.nix-profile"
                "(set -q XDG_STATE_HOME; and echo $XDG_STATE_HOME; or echo $HOME/.local/state)/nix/profile"
                "/run/current-system/sw"
                "/nix/var/nix/profiles/default"
              ];
              makeBinSearchPath = lib.concatMapStringsSep " " (path: "${path}/bin");
            in
            ''
              fish_add_path --move --prepend --path ${makeBinSearchPath profiles}
              set fish_user_paths $fish_user_paths
            ''
          );
        };

        zsh = {
          enable = true;
          # Adopt the 26.05 default: keep zsh dotfiles under XDG config
          # ($XDG_CONFIG_HOME/zsh) instead of $HOME.
          dotDir = "${config.xdg.configHome}/zsh";
          initContent = ''
            if [[ $(ps -o command= -p "$PPID" | awk '{print $1}') != 'fish' ]]
              then
                  exec fish -l
            fi
          '';
        };

        git = {
          enable = true;
          ignores = lib.strings.intersperse "\n" [
            (builtins.readFile ./files/config/gitignore)
            "# direnv patterns"
            ".envrc.secrets"
          ];

          settings = {
            user = {
              name = "Benjamin Boudreau";
              email = "boudreau.benjamin@gmail.com";
              useConfigOnly = true;
            };
            alias = {
              up = "!git remote update -p; git merge --ff-only @{u}; git submodule update --init";
              cleanup = "!git branch --merged | grep  -v '\\*\\|main\\|develop\\|master' | xargs -n 1 -r git branch -d";
              prettylog = "log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(r) %C(bold blue)<%an>%Creset' --abbrev-commit --date=relative";
              root = "rev-parse --show-toplevel";
              stash-all = "stash save --include-untracked";
            };
            branch.autoSetupRebase = "always";
            # Only auto-set upstream when the new branch name matches the remote
            # branch (git 2.36+). Prevents `worktree add -b feat origin/main`
            # from arming a bare `git push` to target main.
            branch.autoSetupMerge = "simple";
            core.askPass = "";
            core.hooksPath = "${gitHooksDir}";
            credential.helper = "store";
            github.user = "seriousben";
            # "simple" refuses a bare push when the upstream name differs from
            # the local branch name; "tracking" pushed to whatever the upstream
            # was, which once force-moved main from a worktree branch.
            push.default = "simple";
            push.autoSetupRemote = true;
            init.defaultBranch = "main";
            status = {
              submoduleSummary = "true";
              showUntrackedFiles = "all";
            };
          };
        };

        pyenv = {
          enable = true;
        };

        neovim = {
          enable = true;
          defaultEditor = true;
          viAlias = true;
          # Adopt the 26.05 defaults explicitly (no Ruby/Python3 providers) to
          # drop them from the closure and silence the stateVersion < 26.05 warning.
          withRuby = false;
          withPython3 = false;
          extraConfig = "
          set clipboard=unnamedplus
          colorscheme dracula

          \" Highlight trailing whitespace
          highlight ExtraWhitespace ctermbg=red guibg=#FF4444
          match ExtraWhitespace /\\s\\+$/

          \" Auto-remove trailing whitespace on save
          autocmd BufWritePre * :%s/\\s\\+$//e
        ";
          plugins = with pkgs; [
            vimPlugins.dracula-nvim
            vimPlugins.nvim-lastplace
          ];
        };
      };

      home.file.".psqlrc" = {
        text = ''
          \set HISTCONTROL ignoredups
          \timing on
          \pset null '∅'
          \pset linestyle unicode
          \pset border 2
          \setenv PAGER 'less -S'
        '';
      };
    }

    # ── Nix access tokens ──────────────────────────────────────────────
    (lib.mkIf cfg.nix.includeAccessTokens {
      xdg.configFile."nix/nix.conf".text = ''
        !include nix-access-tokens.conf
      '';
    })

    # ── GPG signing ────────────────────────────────────────────────────
    (lib.mkIf cfg.git.gpgSign {
      programs.git.signing = {
        key = "A29A33BE12C39BE2";
        signByDefault = true;
      };
    })

    # ── SSH URL rewrite ────────────────────────────────────────────────
    (lib.mkIf cfg.git.sshRewrite {
      programs.git.settings.url = {
        "git@github.com:" = {
          pushInsteadOf = "https://github.com/";
          insteadOf = "https://github.com/";
        };
      };
    })
  ];
}
