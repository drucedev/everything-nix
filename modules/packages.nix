{ inputs, ... }:

let
  sharedCli =
    pkgs: with pkgs; [
      bat
      lsd
      fd
      ripgrep
      fzf
      curl
      ffmpeg
      tree-sitter
      gcc
      zoxide
      fastfetch
      proton-pass-cli
      cliamp
      stow
      starship
      mise
      python3
      nodejs_24
      gnumake
      jq
      gh
      git
      btop
      neovim
    ];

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
    ];

  ivaldiAgentPackages =
    pkgs:
    agentTools pkgs
    ++ [
      (t3code pkgs)
      pkgs.age
      pkgs.tmux
      pkgs.unzip
    ];

  druceApps =
    pkgs: with pkgs; [
      zed-editor
      ghostty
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

  thorExtraPackages =
    pkgs:
    let
      ai = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    with pkgs;
    [
      brave
      (discord pkgs)
      xwayland-satellite
      xdg-user-dirs
      nautilus
      fuzzel
      quickshell
      swaylock
      wl-clipboard
      awww
      vintagestory
      ai.grok-bot
      ai.beads
      ai.beads-viewer
      (t3code pkgs).desktop
      inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.desktop
    ]
    ++ agentTools pkgs;

in
{
  config.nixos.thor =
    { pkgs, ... }:
    {
      environment.systemPackages = sharedCli pkgs ++ druceApps pkgs ++ thorExtraPackages pkgs;
    };

  config.nixos.ivaldi =
    { pkgs, ... }:
    {
      environment.systemPackages = sharedCli pkgs ++ ivaldiAgentPackages pkgs;
    };
}
