# Hyprland + Waybar desktop, Tokyo Night theme.
# Runs next to GNOME: pick "Hyprland" from the gear menu on the GDM login screen.
{ config, pkgs, ... }:
let
  # Tokyo Night palette
  c = {
    bg = "1a1b26";
    bgDark = "16161e";
    surf = "292e42";
    border = "414868";
    comment = "565f89";
    fg = "c0caf5";
    blue = "7aa2f7";
    purple = "bb9af7";
    cyan = "7dcfff";
    green = "9ece6a";
    orange = "ff9e64";
    red = "f7768e";
    yellow = "e0af68";
  };
  font = "JetBrainsMono Nerd Font";
  launcher = "pkill rofi || rofi -show drun";

  # Wallpapers: drop images into ~/Dotfiles/nixos/wallpapers (no rebuild needed).
  # `wallpaper next|prev|restore` cycles through them and remembers the last one.
  wallpaper = pkgs.writeShellApplication {
    name = "wallpaper";
    runtimeInputs = with pkgs; [
      awww
      libnotify
      findutils
      coreutils
    ];
    text = ''
      dir="$HOME/Pictures/Wallpapers"
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper"
      mode="''${1:-next}"

      mapfile -t walls < <(find -L "$dir" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' \
        -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) | sort)
      n=''${#walls[@]}
      if (( n == 0 )); then
        [[ $mode == restore ]] || notify-send "Wallpaper" "No images in $dir"
        exit 0
      fi

      current=$(cat "$state" 2>/dev/null || true)
      idx=-1
      for i in "''${!walls[@]}"; do
        [[ ''${walls[$i]} == "$current" ]] && idx=$i
      done

      transition=(--transition-type center --transition-duration 1)
      case "$mode" in
        next) idx=$(( (idx + 1) % n )) ;;
        prev) (( idx < 0 )) && idx=0; idx=$(( (idx - 1 + n) % n )) ;;
        restore)
          (( idx < 0 )) && idx=0
          transition=(--transition-type none)
          # wait (max 5s) for awww-daemon to come up at login
          for _ in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.1; done
          ;;
        *) echo "usage: wallpaper [next|prev|restore]" >&2; exit 1 ;;
      esac

      awww img "''${walls[$idx]}" --resize crop "''${transition[@]}"
      mkdir -p "$(dirname "$state")"
      printf '%s\n' "''${walls[$idx]}" > "$state"
    '';
  };
in
{
  # ~/Pictures/Wallpapers -> the repo folder, so new images work without a rebuild
  home.file."Pictures/Wallpapers".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Dotfiles/nixos/wallpapers";

  home.packages = with pkgs; [
    awww # wallpaper daemon (formerly swww)
    wallpaper
    hyprshot # screenshots
    brightnessctl
    playerctl
    pavucontrol # volume mixer (click the volume pill)
    networkmanagerapplet # wifi icon in the tray
  ];

  # ---------------------------------------------------------------- Hyprland
  wayland.windowManager.hyprland = {
    enable = true;
    # Use the Hyprland installed by programs.hyprland in configuration.nix
    package = null;
    portalPackage = null;
    # Hyprland 0.55+ only reads Lua config (hyprland.lua)
    configType = "lua";

    extraConfig = ''
      ---- Monitors ----
      hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

      ---- Cursor (theme installed by home.pointerCursor below) ----
      hl.env("XCURSOR_THEME", "${config.home.pointerCursor.name}")
      hl.env("XCURSOR_SIZE", "${toString config.home.pointerCursor.size}")
      hl.env("HYPRCURSOR_THEME", "${config.home.pointerCursor.name}")
      hl.env("HYPRCURSOR_SIZE", "${toString config.home.pointerCursor.size}")

      ---- Autostart ----
      hl.on("hyprland.start", function()
        hl.exec_cmd("waybar")
        hl.exec_cmd("awww-daemon")
        hl.exec_cmd("wallpaper restore")
        hl.exec_cmd("${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent")
      end)

      ---- Look and feel (Tokyo Night) ----
      hl.config({
        general = {
          gaps_in = 4,
          gaps_out = 8,
          border_size = 2,
          col = {
            active_border = { colors = { "rgb(${c.blue})", "rgb(${c.purple})" }, angle = 45 },
            inactive_border = "rgb(${c.border})",
          },
          layout = "dwindle",
        },
        decoration = {
          rounding = 10,
          rounding_power = 2,
          active_opacity = 1.0,
          inactive_opacity = 0.95,
          shadow = { enabled = true, range = 12, render_power = 3, color = 0xee0b0c10 },
          blur = { enabled = true, size = 6, passes = 2, vibrancy = 0.17 },
        },
        animations = { enabled = true },
        dwindle = { preserve_split = true },
        misc = {
          disable_hyprland_logo = true,
          disable_splash_rendering = true,
          background_color = "rgb(${c.bg})",
        },
        input = {
          kb_layout = "us",
          kb_options = "caps:swapescape",
          follow_mouse = 1,
          sensitivity = 0.25, -- -1.0 (slow) .. 1.0 (fast), default 0
          touchpad = { natural_scroll = true, tap_to_click = true },
        },
      })

      hl.curve("snappy", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
      hl.curve("smooth", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
      hl.animation({ leaf = "windows", enabled = true, speed = 5, bezier = "snappy" })
      hl.animation({ leaf = "windowsOut", enabled = true, speed = 4, bezier = "smooth", style = "popin 80%" })
      hl.animation({ leaf = "border", enabled = true, speed = 6, bezier = "smooth" })
      hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "smooth" })
      hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth", style = "slide" })

      -- 3-finger swipe to switch workspaces
      hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

      ---- Keybinds (mirror your GNOME setup) ----
      local bind = hl.bind
      local exec = hl.dsp.exec_cmd
      local launcher = "${launcher}"

      -- Your custom binds
      bind("ALT + G", exec("kitty"))

      -- GNOME window controls
      bind("ALT + F4", hl.dsp.window.close())
      bind("SUPER + Q", hl.dsp.window.close())
      local function cycle(forward)
        return function()
          hl.dispatch(hl.dsp.window.cycle_next({ next = forward }))
          hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
        end
      end
      bind("ALT + Tab", cycle(true))
      bind("SUPER + Tab", cycle(true))
      bind("ALT + SHIFT + Tab", cycle(false))
      bind("SUPER + SHIFT + Tab", cycle(false))
      bind("SUPER + Up", hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }))
      bind("SUPER + Down", hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" }))
      bind("ALT + F10", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
      bind("SUPER + Left", hl.dsp.window.move({ direction = "left" }))
      bind("SUPER + Right", hl.dsp.window.move({ direction = "right" }))

      -- Launcher: tap Super alone (like the GNOME overview), or Super+A
      bind("Super_L", exec(launcher), { release = true })
      bind("SUPER + A", exec(launcher))
      bind("ALT + F2", exec("pkill rofi || rofi -show run"))

      -- Workspaces
      for i = 1, 9 do
        bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
        bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
      end
      bind("SUPER + Home", hl.dsp.focus({ workspace = 1 }))
      bind("SUPER + SHIFT + Home", hl.dsp.window.move({ workspace = 1 }))
      for _, keys in ipairs({ "SUPER + Page_Up", "CTRL + ALT + Left", "SUPER + ALT + Left" }) do
        bind(keys, hl.dsp.focus({ workspace = "r-1" }))
      end
      for _, keys in ipairs({ "SUPER + Page_Down", "CTRL + ALT + Right", "SUPER + ALT + Right" }) do
        bind(keys, hl.dsp.focus({ workspace = "r+1" }))
      end
      bind("SUPER + SHIFT + Page_Up", hl.dsp.window.move({ workspace = "r-1" }))
      bind("SUPER + SHIFT + Page_Down", hl.dsp.window.move({ workspace = "r+1" }))
      bind("CTRL + SHIFT + ALT + Left", hl.dsp.window.move({ workspace = "r-1" }))
      bind("CTRL + SHIFT + ALT + Right", hl.dsp.window.move({ workspace = "r+1" }))

      -- Screenshots (saved to ~/Pictures/Screenshots and copied to clipboard)
      bind("Print", exec("hyprshot -m region -o ~/Pictures/Screenshots"))
      bind("SHIFT + Print", exec("hyprshot -m output -o ~/Pictures/Screenshots"))
      bind("ALT + Print", exec("hyprshot -m window -o ~/Pictures/Screenshots"))

      -- Lock screen (same key as GNOME)
      bind("SUPER + L", exec("hyprlock"))

      -- Log out (back to the GDM login screen)
      bind("SUPER + SHIFT + E", exec("loginctl terminate-session self"))

      -- Tiling extras (GNOME has no equivalent)
      bind("SUPER + F", hl.dsp.window.float({ action = "toggle" }))
      bind("SUPER + J", hl.dsp.layout("togglesplit"))
      bind("SUPER + SHIFT + Left", hl.dsp.focus({ direction = "left" }))
      bind("SUPER + SHIFT + Right", hl.dsp.focus({ direction = "right" }))
      bind("SUPER + SHIFT + Up", hl.dsp.focus({ direction = "up" }))
      bind("SUPER + SHIFT + Down", hl.dsp.focus({ direction = "down" }))
      bind("SUPER + M", exec("makoctl restore")) -- bring back last notification
      -- Focus Spotify if it's open, otherwise launch it
      bind("SUPER + S", function()
        for _, w in ipairs(hl.get_windows()) do
          if w.class:lower() == "spotify" then
            hl.dispatch(hl.dsp.focus({ window = w }))
            return
          end
        end
        hl.exec_cmd("spotify")
      end)

      -- Wallpapers (images in ~/Dotfiles/nixos/wallpapers)
      bind("SUPER + W", exec("wallpaper next"))
      bind("SUPER + SHIFT + W", exec("wallpaper prev"))

      -- Super + drag to move, Super + right-drag to resize
      bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
      bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

      -- Media / brightness keys
      local held = { locked = true, repeating = true }
      bind("XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
      bind("XF86AudioLowerVolume", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
      bind("XF86MonBrightnessUp", exec("brightnessctl -e4 -n2 set 5%+"), held)
      bind("XF86MonBrightnessDown", exec("brightnessctl -e4 -n2 set 5%-"), held)
      bind("XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
      bind("XF86AudioMicMute", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
      bind("XF86AudioPlay", exec("playerctl play-pause"), { locked = true })
      bind("XF86AudioPause", exec("playerctl play-pause"), { locked = true })
      bind("XF86AudioNext", exec("playerctl next"), { locked = true })
      bind("XF86AudioPrev", exec("playerctl previous"), { locked = true })
    '';
  };

  # ---------------------------------------------------------------- Waybar
  programs.waybar = {
    enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      height = 34;
      margin-top = 6;
      margin-left = 8;
      margin-right = 8;
      spacing = 6;

      modules-left = [
        "hyprland/workspaces"
        "mpris"
      ];
      modules-center = [ "clock" ];
      modules-right = [
        "network"
        "bluetooth"
        "battery"
        "tray"
      ];

      "hyprland/workspaces" = {
        format = "{name}";
        active-only = true;
      };
      clock = {
        interval = 1;
        format = "{:%a %d %H:%M:%S}"; # e.g. "Mon 07  14:32:08"
        tooltip-format = "<tt>{calendar}</tt>";
      };
      mpris = {
        player = "spotify";
        format = "{status_icon}  {dynamic}";
        format-paused = "{status_icon}  <i>{dynamic}</i>";
        dynamic-order = [
          "title"
          "artist"
        ];
        dynamic-len = 40;
        status-icons = {
          playing = "󰓇";
          paused = "󰏤";
        };
        tooltip-format = "{title}\n{artist} · {album}";
        on-click = "playerctl -p spotify play-pause";
        on-scroll-up = "playerctl -p spotify next";
        on-scroll-down = "playerctl -p spotify previous";
      };
      network = {
        format-wifi = "󰤨  {essid}";
        format-ethernet = "󰈀  wired";
        format-disconnected = "󰤭  offline";
        tooltip-format = "{ifname}: {ipaddr}";
        on-click = "kitty nmtui";
      };
      bluetooth = {
        format = "󰂯";
        format-disabled = "󰂲";
        format-off = "󰂲";
        format-connected = "󰂱  {device_alias}";
        format-connected-battery = "󰂱  {device_alias} {device_battery_percentage}%";
        tooltip-format-connected = "{device_enumerate}";
        tooltip-format-enumerate-connected = "{device_alias}";
        on-click = "blueman-manager";
      };
      battery = {
        states = {
          warning = 25;
          critical = 10;
        };
        format = "{icon}  {capacity}%";
        format-charging = "󰂄  {capacity}%";
        format-icons = [
          "󰁺"
          "󰁼"
          "󰁾"
          "󰂀"
          "󰂂"
          "󰁹"
        ];
      };
      tray.spacing = 8;
    };

    style = ''
      * {
        font-family: "${font}";
        font-size: 13px;
        border: none;
        min-height: 0;
      }
      window#waybar {
        background: transparent;
        color: #${c.fg};
      }
      #workspaces, #clock, #mpris, #network, #bluetooth, #battery, #tray {
        background: #${c.bg};
        border: 1px solid #${c.surf};
        border-radius: 999px;
        padding: 2px 14px;
      }
      #workspaces { padding: 2px 6px; }
      #workspaces button {
        color: #${c.comment};
        padding: 0 8px;
        border-radius: 999px;
        background: transparent;
      }
      #workspaces button.active {
        color: #${c.bg};
        background: linear-gradient(90deg, #${c.blue}, #${c.purple});
      }
      #workspaces button:hover { background: #${c.surf}; color: #${c.fg}; }
      #clock { color: #${c.blue}; font-weight: bold; }
      #mpris { color: #${c.green}; }
      #mpris.paused { color: #${c.comment}; }
      #network { color: #${c.cyan}; }
      #network.disconnected { color: #${c.red}; }
      #bluetooth { color: #${c.blue}; }
      #bluetooth.disabled, #bluetooth.off { color: #${c.comment}; }
      #battery { color: #${c.green}; }
      #battery.charging { color: #${c.yellow}; }
      #battery.warning:not(.charging) { color: #${c.orange}; }
      #battery.critical:not(.charging) { color: #${c.red}; }
      tooltip { background: #${c.bgDark}; border: 1px solid #${c.border}; border-radius: 10px; }
    '';
  };

  # ---------------------------------------------------------------- Launcher
  programs.rofi = {
    enable = true;
    settings = {
      font = "${font} 12";
      show-icons = true;
      display-drun = "";
      display-run = "";
      drun-display-format = "{name}";
    };
    theme =
      let
        inherit (config.lib.formats.rasi) mkLiteral;
      in
      {
        "*" = {
          bg = mkLiteral "#${c.bg}";
          surf = mkLiteral "#${c.surf}";
          fg = mkLiteral "#${c.fg}";
          blue = mkLiteral "#${c.blue}";
          muted = mkLiteral "#${c.comment}";
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "@fg";
        };
        window = {
          width = mkLiteral "560px";
          background-color = mkLiteral "@bg";
          border = mkLiteral "2px";
          border-color = mkLiteral "@blue";
          border-radius = mkLiteral "12px";
          padding = mkLiteral "14px";
        };
        inputbar = {
          background-color = mkLiteral "@surf";
          border-radius = mkLiteral "8px";
          padding = mkLiteral "8px 12px";
          spacing = mkLiteral "10px";
          children = map mkLiteral [
            "prompt"
            "entry"
          ];
        };
        prompt.text-color = mkLiteral "@blue";
        entry.placeholder-color = mkLiteral "@muted";
        listview = {
          lines = 8;
          spacing = mkLiteral "4px";
          margin = mkLiteral "10px 0 0 0";
        };
        element = {
          padding = mkLiteral "7px 10px";
          border-radius = mkLiteral "8px";
          spacing = mkLiteral "10px";
        };
        "element selected" = {
          background-color = mkLiteral "@surf";
          text-color = mkLiteral "@blue";
        };
        element-icon.size = mkLiteral "1.3em";
        element-text.text-color = mkLiteral "inherit";
      };
  };

  # ---------------------------------------------------------------- Notifications
  services.mako = {
    enable = true;
    settings = {
      font = "${font} 11";
      background-color = "#${c.bg}";
      text-color = "#${c.fg}";
      border-color = "#${c.blue}";
      border-size = 2;
      border-radius = 10;
      padding = "12";
      margin = "10";
      default-timeout = 5000;
    };
  };

  # ---------------------------------------------------------------- Lock screen
  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      # Unlock with the fingerprint reader (or type the password)
      auth."fingerprint:enabled" = true;
      background = [
        {
          color = "rgb(${c.bg})";
        }
      ];
      label = [
        {
          text = "$TIME";
          font_family = font;
          font_size = 72;
          color = "rgb(${c.blue})";
          position = "0, 120";
          halign = "center";
          valign = "center";
        }
      ];
      input-field = [
        {
          size = "280, 50";
          rounding = 12;
          outline_thickness = 2;
          outer_color = "rgb(${c.blue}) rgb(${c.purple}) 45deg";
          inner_color = "rgb(${c.surf})";
          font_color = "rgb(${c.fg})";
          check_color = "rgb(${c.yellow})";
          fail_color = "rgb(${c.red})";
          placeholder_text = "Password or fingerprint";
          fade_on_empty = false;
          position = "0, -20";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };

  # ---------------------------------------------------------------- Idle / lid lock
  # Locks the screen before suspend (closing the lid suspends via logind).
  services.hypridle = {
    enable = true;
    settings.general = {
      lock_cmd = "pidof hyprlock || hyprlock";
      before_sleep_cmd = "loginctl lock-session";
      after_sleep_cmd = "hyprctl dispatch dpms on";
    };
  };

  # ---------------------------------------------------------------- Cursor
  home.pointerCursor = {
    enable = true;
    package = pkgs.catppuccin-cursors.mochaBlue;
    name = "catppuccin-mocha-blue-cursors";
    size = 20; # standard is 24
    gtk.enable = true; # same cursor in GTK apps (Firefox, GNOME apps)
    hyprcursor.enable = true; # Hyprland draws it natively (sharp at any size)
  };

  # ---------------------------------------------------------------- Kitty
  programs.kitty = {
    enable = true;
    themeFile = "tokyo_night_night";
    # Carried over from the old hand-written ~/.config/kitty/kitty.conf
    keybindings."ctrl+shift+p" =
      ''launch --type=overlay sh -c 'printf "Power off? [y/N] "; read a; [ "$a" = y ] && systemctl poweroff' '';
  };
}
