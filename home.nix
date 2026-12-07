{ pkgs, inputs, ... }: {
  imports = [
    inputs.tas.homeManagerModules.default
    ./hyprland.nix
  ];

  programs.tas = {
    enable = true;
    userId = "8666168";
    settings.EAB_FIREFOX = true;
    defaults = [
      "Worked on homework"
      "Worked on Aliens Attack"
    ];
  };

  home = {
    username = "wyatta";
    homeDirectory = "/home/wyatta";
    stateVersion = "26.11";
  };

  programs.git = {
    enable = true;

    # signing = {
    #   key = "${config.home.homeDirectory}/.ssh/id_ed25519";
    #   signByDefault = true;
    # };
    #
    settings = {
      user = {
        name = "wyattarellano";
        email = "wyatt.m.arellano@gmail.com";
      };

      init.defaultBranch = "main";

      core = {
        compression = 9;
        whitespace = "error";
        preloadindex = true;
      };

      push = {
        default = "current";
        autoSetupRemote = true;
        followTags = true;
      };

      pull = {
        default = "current";
        rebase = true;
      };

      rebase = {
        autoStash = true;
        missingCommitsCheck = "warn";
      };

      branch.sort = "-committerdate";
      tag.sort = "-taggerdate";

      status = {
        branch = true;
        showStash = true;
        showUntrackedFiles = "all";
      };

      #
      # gpg = {
      #   format = "ssh";
      #   "ssh".allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";
      # };

    };
  };
  programs.bash = {
    enable = true;
    shellAliases = {
      lg = "lazygit";
      nv = "nvim";
    };
  };

  programs.lazygit = {
    enable = true;
    settings = {
      gui.showIcons = true;
    };
  };

  programs.neovim = {
    enable = true;
    plugins = with pkgs.vimPlugins; [
      tokyonight-nvim
      nvim-lspconfig
      conform-nvim
      mini-pairs
      mini-surround
    ];
    extraPackages = with pkgs; [
      pyright
      nil
      ruff
      nixfmt
      racket
      wl-clipboard
      typescript # TS 7 native `tsc --lsp`: JavaScript/TypeScript language server
      vscode-langservers-extracted # HTML + CSS language servers
      prettierd # Prettier formatter (daemon, fast on save)
    ];
    initLua = builtins.readFile ./nvim/init.lua;
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      clock-show-seconds = true;
    };

    "org/gnome/desktop/input-sources" = {
      xkb-options = [ "caps:swapescape" ];
    };

    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/kitty/"
      ];
    };

    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/kitty" = {
      name = "Open Kitty";
      command = "kitty";
      binding = "<Alt>g";
    };
  };
}
