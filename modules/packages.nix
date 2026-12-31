{ inputs, lib, ... }:

let
  t3code =
    pkgs:
    let
      ai = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    ai.t3code.override {
      providerPackages = [
        ai.claude-code
        ai.codex
      ];
    };

  agentTools =
    pkgs:
    let
      ai = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    [
      ai.pi
      ai.claude-code
      ai.codex
      ai.open-code-review
      inputs.agent-kit.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];

  discord =
    pkgs:
    pkgs.discord.override {
      unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.jq ];
        postInstall = old.postInstall + ''
          for app in $out/opt/*/; do
            jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        '';
      });
    };

  # Drop once nixos-unstable includes https://github.com/NixOS/nixpkgs/pull/607275.
  python =
    pkgs:
    if pkgs.python3.pythonAtLeast "3.14" then
      pkgs.python3
      // {
        doc = pkgs.python3.doc.overrideAttrs {
          preBuildSphinx = "ln -s Doc/tools tools";
        };
      }
    else
      pkgs.python3;

in
{
  options.packageSets = lib.mkOption {
    type = lib.types.attrsOf (lib.types.functionTo (lib.types.listOf lib.types.package));
    description = "Package groups resolved with the consuming host's pkgs.";
  };

  config.packageSets = {
    essentials =
      pkgs: with pkgs; [
        curl
        git
        jq
      ];

    shell =
      pkgs: with pkgs; [
        bat
        lsd
        fzf
        zoxide
        fastfetch
        starship
        btop
        neovim
      ];

    zshPlugins =
      pkgs: with pkgs; [
        oh-my-zsh
        zsh-autosuggestions
        zsh-completions
        zsh-fzf-tab
        zsh-syntax-highlighting
      ];

    neovimPlugins =
      pkgs:
      let
        start = name: path: {
          name = "share/nvim/site/pack/nixpkgs/start/${name}";
          inherit path;
        };
      in
      [
        (pkgs.linkFarm "neovim-plugins" [
          (start "mini.nvim" pkgs.vimPlugins.mini-nvim)
          (start "catppuccin" pkgs.vimPlugins.catppuccin-nvim)
        ])
      ];

    development =
      pkgs: with pkgs; [
        fd
        ripgrep
        sd
        ffmpeg
        tree-sitter
        gcc
        mise
        (python pkgs)
        nodejs_24
        gnumake
        gh
      ];

    niriSession =
      pkgs: with pkgs; [
        xwayland-satellite
        xdg-user-dirs
        nautilus
        quickshell
        swaylock
        wl-clipboard
        awww
      ];

    hyprlandSession =
      pkgs: with pkgs; [
        xdg-user-dirs
        nautilus
        quickshell
        swaylock
        wl-clipboard
        awww
        grim
        slurp
      ];

    desktop =
      pkgs: with pkgs; [
        zed-editor
        ghostty
        proton-pass-cli
        cliamp
        brave
        (discord pkgs)
        vintagestory
      ];

    desktopAgents =
      pkgs:
      let
        ai = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      agentTools pkgs
      ++ [
        ai.grok-bot
        ai.beads
        ai.beads-viewer
        (t3code pkgs).desktop
        (pkgs.callPackage ../packages/pi-roam/package.nix { })
      ];

    serverAgents =
      pkgs:
      agentTools pkgs
      ++ [
        (t3code pkgs)
        pkgs.age
        pkgs.tmux
        pkgs.unzip
      ];
  };
}
