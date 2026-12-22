{ config, lib, pkgs, flake-inputs, ... }:

with lib;
let
  cfg = config.dev;

  darwin = pkgs.stdenv.hostPlatform.isDarwin;
  comma = flake-inputs.nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.comma-with-db;
  commaPicker = pkgs.writeShellScript "ai-comma-picker" ''
    mapfile -t choices
    for choice in "''${choices[@]}"; do
      if [[ $choice == "$AI_COMMA_PACKAGE" ]]; then
        printf '%s\n' "$choice"
        exit 0
      fi
    done
    printf 'Choose a provider with ai-comma --package PROVIDER COMMAND:\n' >&2
    printf '  %s\n' "''${choices[@]}" >&2
    exit 1
  '';
  aiComma = pkgs.writeShellApplication {
    name = "ai-comma";
    text = ''
      if [[ ''${1-} == --package && $# -ge 3 ]]; then
        export AI_COMMA_PACKAGE="$2"
        shift 2
      else
        export AI_COMMA_PACKAGE="''${1-}.out"
      fi
      if [[ -z ''${1-} || $1 == -* || $1 == */* ]]; then
        printf 'Usage: ai-comma [--package PROVIDER] COMMAND [ARGS...]\n' >&2
        exit 2
      fi
      executable=$(${comma}/bin/comma --cache-level 0 -P ${commaPicker} -x "$1")
      [[ -n $executable ]] || exit 1
      shift
      exec "$executable" "$@"
    '';
  };
  sudoAskpass = pkgs.writeShellScript "opencode-askpass" (if darwin then ''
    exec /usr/bin/osascript <<'APPLESCRIPT'
    set commandText to system attribute "OPENCODE_SUDO_COMMAND"
    return text returned of (display dialog commandText & return & return & "Password:" with title "OpenCode sudo" default answer "" with hidden answer)
    APPLESCRIPT
  '' else ''
    exec ${pkgs.zenity}/bin/zenity --entry --hide-text --no-markup \
      --title="OpenCode sudo" --text="$OPENCODE_SUDO_COMMAND"$'\n\nPassword:'
  '');
  sudoWrapper = pkgs.writeShellScriptBin "sudo" ''
    printf -v OPENCODE_SUDO_COMMAND '%q ' sudo "$@"
    export OPENCODE_SUDO_COMMAND SUDO_ASKPASS=${sudoAskpass}
    exec ${if darwin then "/usr/bin/sudo" else "/run/wrappers/bin/sudo"} -A -k "$@"
  '';
  sudoPlugin = pkgs.writeText "opencode-sudo.js" ''
    export default async () => ({
      "shell.env": async (_, { env }) => {
        env.PATH = "${sudoWrapper}/bin:" + (env.PATH ?? process.env.PATH)
      },
    })
  '';

  opencodeConfig = {
    "$schema" = "https://opencode.ai/config.json";
    model = "openai/gpt-5.6-terra";
    plugin = [
      "file://${sudoPlugin}"
      # "@simonwjackson/opencode-direnv"
      # "@zenobius/opencode-background"
      "envsitter-guard@latest"
      # "@dietrichgebert/ponytail"
      # "superpowers@git+https://github.com/obra/superpowers.git#v5.0.7"
    ];
    autoupdate = false;
    small_model = "openai/gpt-5.6-luna";
    mcp = {
      ghidra = {
        type = "local";
        command = [ "bridge_mcp_ghidra" "--ghidra-server" "http://127.0.0.1:8082/" ];
        enabled = false;
      };
      shadcn = {
        type = "local";
        command = [ "npx" "-y" "shadcn@latest" "mcp" ];
        enabled = false;
      };
    };
    agent =
      {
        build = {
          mode = "primary";
          model = "openai/gpt-6.3-astra";
          prompt = "{file:./prompts/build.md}";
          permission = {
            edit = "allow";
            bash = "allow";
          };
        };
        plan = {
          mode = "primary";
          model = "openai/gpt-6.3-astra";
        };
        general = {
          mode = "subagent";
          model = "openai/gpt-6.3-astra";
        };
        explore = {
          mode = "subagent";
          model = "openai/gpt-6.1-terra";
        };
      };
    provider = { };
  };

  opencodeConfigFile = pkgs.writeText "opencode.json" (builtins.toJSON (lib.recursiveUpdate opencodeConfig cfg.ai.opencodeOverrides));
  opencode = flake-inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  options.dev.ai.opencodeOverrides = mkOption {
    type = (pkgs.formats.json { }).type;
    default = { };
    description = "Host-specific overrides for the shared OpenCode configuration.";
  };

  config = mkIf cfg.ai.enable {
    home.file = {
      ".config/opencode/opencode.json".source = opencodeConfigFile;
      ".config/opencode/tui.json" = mkIf darwin {
        text = builtins.toJSON {
          "$schema" = "https://opencode.ai/tui.json";
          plugin = [ "@hxnnxs/opencode-voice@0.2.4" ];
        };
      };
      ".config/opencode/AGENTS.md".source = ../../configs/opencode/AGENTS.md;
      ".config/opencode/prompts/build.md".source = ../../configs/opencode/prompts/build.md;
      # ".config/opencode/nixtools".source = ../../configs/opencode/nixtools;
      # ".config/opencode/nixplugin".source = ../../configs/opencode/plugin;
      # ".config/opencode/agent".source = ../../configs/opencode/agent;
      ".config/opencode/themes".source = ../../configs/opencode/themes;
      ".config/opencode/skills".source = ../../configs/opencode/skills;
    };

    # Bun doesn't handle dynamic import() with symlinks, so copy nixtools to tool/ and nixplugin to plugin/
    home.activation.setupOpencodeTools = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p ~/.config/opencode/tool
      # cp -f ~/.config/opencode/nixtools/* ~/.config/opencode/tool/
      # chmod 600 ~/.config/opencode/tool/*
      
      if [ -d ~/.config/opencode/nixplugin ]; then
        cp -f ~/.config/opencode/nixplugin/* ~/.config/opencode/plugin/
        chmod 600 ~/.config/opencode/plugin/*.ts 2>/dev/null || true
      fi
    '';

    home.sessionVariables = {
      # OPENCODE_DISABLE_DEFAULT_PLUGINS = "true";
    };
    home.packages = with pkgs; [
      aiComma
      pi-coding-agent
      pkgs.opencode
      # broken atm wating for flake to include codesign util 
      # (opencode.override {
      #   node_modules = opencode.node_modules.override { hash = "sha256-9JDPylBvKDqH0qn+iTJZ5GF3CXtj0vgyRewzLMIE/nw="; };
      # })

      # claude code currently broken
      # claude-code

      # this too the power of AI everyone
      # gemini-cli
    ] ++ optional darwin pkgs.ffmpeg;
  };
}
