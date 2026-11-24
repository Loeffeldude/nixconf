{ config, pkgs, ... }: {
  # Settings for making MacOS berable
  #
  # TODO: I should probably split this up like I did in NixOS
  #
  system.primaryUser = "${config.primaryUser}";

  system.defaults = {
    NSGlobalDomain = {
      "com.apple.swipescrolldirection" = false;
      _HIHideMenuBar = true;
    };
    CustomUserPreferences = {
      "com.apple.symbolichotkeys" = {
        AppleSymbolicHotKeys = {
          "31" = {
            enabled = false;
          };
        };
      };
    };
    dock = {
      launchanim = false;
      mineffect = "scale";
      autohide = true;
    };
  };
  system.keyboard.enableKeyMapping = true;
  system.keyboard.remapCapsLockToEscape = true;
  # Swaps Command and CTRL
  # I am not relearning my muscle memory
  system.keyboard.userKeyMapping = [
    # {
    #   HIDKeyboardModifierMappingSrc = 30064771296;
    #   HIDKeyboardModifierMappingDst = 30064771299;
    # }
    # {
    #   HIDKeyboardModifierMappingSrc = 30064771299;
    #   HIDKeyboardModifierMappingDst = 30064771296;
    #
    # }
  ];

  services.aerospace.enable = true;
  services.aerospace.settings =
    let
      wezterm = pkgs.wezterm;
    in
    {
      enable-normalization-flatten-containers = true;
      enable-normalization-opposite-orientation-for-nested-containers = true;

      accordion-padding = 30;
      default-root-container-layout = "tiles";
      default-root-container-orientation = "auto";

      key-mapping.preset = "qwerty";

      on-focused-monitor-changed = [ "move-mouse monitor-lazy-center" ];
      automatically-unhide-macos-hidden-apps = false;

      exec-on-workspace-change = [
        "/bin/bash"
        "-c"
        "${pkgs.sketchybar}/bin/sketchybar --trigger aerospace_workspace_change FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE"
      ];

      gaps = {
        inner.horizontal = 10;
        inner.vertical = 10;
        outer.left = 10;
        outer.bottom = 10;
        outer.top = 42;
        outer.right = 10;
      };

      mode.main.binding = {
        ctrl-alt-enter = ''exec-and-forget ${wezterm}/bin/wezterm start'';

        # Layout switching
        ctrl-alt-shift-comma = "layout tiles horizontal vertical";
        ctrl-alt-shift-period = "layout accordion horizontal vertical";

        # Focus (QWERTY hjkl) - using cmd to avoid conflict with neovim
        ctrl-alt-h = "focus left";
        ctrl-alt-j = "focus down";
        ctrl-alt-k = "focus up";
        ctrl-alt-l = "focus right";

        # Move windows
        ctrl-alt-shift-h = "move left";
        ctrl-alt-shift-j = "move down";
        ctrl-alt-shift-k = "move up";
        ctrl-alt-shift-l = "move right";

        # Move windows to monitors
        ctrl-alt-cmd-h = "move-node-to-monitor left";
        ctrl-alt-cmd-l = "move-node-to-monitor right";

        # Resize
        ctrl-alt-cmd-k = "resize smart -50";
        ctrl-alt-cmd-j = "resize smart +50";

        # Workspace switching
        ctrl-cmd-1 = "workspace 1";
        ctrl-cmd-2 = "workspace 2";
        ctrl-cmd-3 = "workspace 3";
        ctrl-cmd-4 = "workspace 4";
        ctrl-cmd-5 = "workspace 5";
        ctrl-cmd-6 = "workspace 6";
        ctrl-cmd-7 = "workspace 7";
        ctrl-cmd-8 = "workspace 8";
        ctrl-cmd-9 = "workspace 9";

        # Move to workspace
        ctrl-cmd-shift-1 = [ "move-node-to-workspace 1" "workspace 1" ];
        ctrl-cmd-shift-2 = [ "move-node-to-workspace 2" "workspace 2" ];
        ctrl-cmd-shift-3 = [ "move-node-to-workspace 3" "workspace 3" ];
        ctrl-cmd-shift-4 = [ "move-node-to-workspace 4" "workspace 4" ];
        ctrl-cmd-shift-5 = [ "move-node-to-workspace 5" "workspace 5" ];
        ctrl-cmd-shift-6 = [ "move-node-to-workspace 6" "workspace 6" ];
        ctrl-cmd-shift-7 = [ "move-node-to-workspace 7" "workspace 7" ];
        ctrl-cmd-shift-8 = [ "move-node-to-workspace 8" "workspace 8" ];
        ctrl-cmd-shift-9 = [ "move-node-to-workspace 9" "workspace 9" ];

        # Fullscreen and other utilities
        ctrl-alt-f = "fullscreen";
        ctrl-alt-tab = "workspace-back-and-forth";
        ctrl-alt-shift-tab = "move-workspace-to-monitor --wrap-around next";
        ctrl-alt-shift-s = "exec-and-forget screencapture -i -c";

        # Enter service mode
        ctrl-alt-s = "mode service";
      };

      workspace-to-monitor-force-assignment = {
        "1" = 1;
        "2" = 1;
        "3" = 2;
        "4" = 2;
        "5" = 3;
        "6" = 3;
      };

      mode.service.binding = {
        esc = [ "reload-config" "mode main" ];
        r = [ "flatten-workspace-tree" "mode main" ];
        f = [ "layout floating tiling" "mode main" ];
        backspace = [ "close-all-windows-but-current" "mode main" ];

        ctrl-alt-shift-h = [ "join-with left" "mode main" ];
        ctrl-alt-shift-j = [ "join-with down" "mode main" ];
        ctrl-alt-shift-k = [ "join-with up" "mode main" ];
        ctrl-alt-shift-l = [ "join-with right" "mode main" ];
      };
    };

  # User settings
  home-manager.users.${config.primaryUser} = {
    home.packages = with pkgs; [
      sbarlua
    ];

    programs.sketchybar = {
      enable = true;
      service.enable = true;
      extraPackages = with pkgs; [ python3 jq bash aerospace switchaudio-osx ];
      config = {
        source = ../configs/sketchybar;
        recursive = true;
      };
    };

    launchd.agents.sketchybar.config.ProgramArguments = [
      "--config"
      "${../configs/sketchybar}/sketchybarrc"
    ];

    targets.darwin.defaults = {
      "com.apple.menuextra.clock".Show24Hour = true;
      NSGlobalDomain = {
        # Localization
        AppleLanguages = [ "en" ];
        AppleLocale = "en_US";
        AppleMeasurementUnits = "Centimeters";
        AppleTemperatureUnit = "Celsius";
        AppleMetricUnits = true;

        # General Settings
        ApplePressAndHoldEnabled = true;
        AppleShowAllExtensions = true;
        # Writing / Typing
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticDashSubstitutionEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticQuoteSubstitutionEnabled = false;
        # Can't spell for shit
        NSAutomaticSpellingCorrectionEnabled = true;

        # Not to sure about this one... really depends on the network store
        # "com.apple.desktopservices".DSDontWriteNetworkStores = false;
        "com.apple.desktopservices".DSDontWriteUSBStores = true;

        # Dock - completely hidden
        "com.apple.dock" = {
          autohide = true;
          autohide-delay = 1000.0;
          autohide-time-modifier = 0.0;
          orientation = "bottom";
          size-immutable = true;
          tilesize = 1;
          show-recents = false;
          static-only = true;
        };
        # Finder
        "com.apple.finder" = {
          AppleShowAllFiles = true;
          ShowPathBar = true;
          ShowStatusBar = true;
        };

        targets.darwin.search = "Google";
      };
    };
  };
}
