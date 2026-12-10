# Hyprland desktop with the Noctalia shell, Tokyo Night theme.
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
  # Noctalia (bar, launcher, wallpaper, lock screen, notifications) is enabled in configuration.nix
  noctalia = "noctalia msg";
  launcher = "${noctalia} panel-toggle launcher";
  lock = "${noctalia} session lock";
in
{
  # ~/Pictures/Wallpapers -> the repo folder, so new images work without a rebuild.
  # Point Noctalia's wallpaper folder at ~/Pictures/Wallpapers in its settings.
  home.file."Pictures/Wallpapers".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Dotfiles/nixos/wallpapers";

  home.packages = with pkgs; [
    hyprshot # screenshots
    brightnessctl
    playerctl
    pavucontrol # volume mixer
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
        hl.exec_cmd("noctalia")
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

      -- Border colors follow the wallpaper: Noctalia's "hyprland" template writes
      -- ~/.config/hypr/noctalia.lua (theme.templates.builtin_ids in Noctalia's settings).
      -- pcall keeps the Tokyo Night borders above if that file doesn't exist yet.
      pcall(function() require("noctalia").apply_theme() end)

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
      bind("ALT + F2", exec(launcher))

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
      bind("SUPER + L", exec("${lock}"))

      -- Log out (back to the GDM login screen)
      bind("SUPER + SHIFT + E", exec("loginctl terminate-session self"))

      -- Tiling extras (GNOME has no equivalent)
      bind("SUPER + F", hl.dsp.window.float({ action = "toggle" }))
      bind("SUPER + J", hl.dsp.layout("togglesplit"))
      bind("SUPER + SHIFT + Left", hl.dsp.focus({ direction = "left" }))
      bind("SUPER + SHIFT + Right", hl.dsp.focus({ direction = "right" }))
      bind("SUPER + SHIFT + Up", hl.dsp.focus({ direction = "up" }))
      bind("SUPER + SHIFT + Down", hl.dsp.focus({ direction = "down" }))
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

      -- Wallpapers (Noctalia; set its folder to ~/Pictures/Wallpapers)
      bind("SUPER + W", exec("${noctalia} wallpaper-next"))
      bind("SUPER + SHIFT + W", exec("${noctalia} wallpaper-previous"))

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

  # ---------------------------------------------------------------- Idle / lid lock
  # Locks the screen before suspend (closing the lid suspends via logind).
  services.hypridle = {
    enable = true;
    settings.general = {
      lock_cmd = lock; # Noctalia lock screen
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
    # Colors follow the wallpaper: Noctalia's kitty template writes this file
    # (theme.templates.builtin_ids = [ "kitty" ] in Noctalia's settings) and reloads kitty.
    extraConfig = "include themes/noctalia.conf";
    settings = {
      background_opacity = "0.85"; # 1.0 = opaque; Hyprland's blur shows through
      dynamic_background_opacity = true; # adjust live: ctrl+shift+a then m / l
    };
    # Carried over from the old hand-written ~/.config/kitty/kitty.conf
    keybindings."ctrl+shift+p" =
      ''launch --type=overlay sh -c 'printf "Power off? [y/N] "; read a; [ "$a" = y ] && systemctl poweroff' '';
  };
}
