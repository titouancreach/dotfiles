{ config, lib, pkgs, neovim-nightly-overlay, ... }:

let
  dotfiles = "${config.home.homeDirectory}/Code/dotfiles";
  # out-of-store links: editable in place without a switch, and vim.pack needs
  # to write its lock file inside the nvim config dirs (store paths are read-only)
  outOfStore = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";

  cspellDict = name: version: hash: pkgs.stdenvNoCC.mkDerivation {
    pname = "cspell-${name}";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/@cspell/${name}/-/${name}-${version}.tgz";
      inherit hash;
    };
    dontBuild = true;
    installPhase = ''
      mkdir -p $out/lib/node_modules/@cspell/${name}
      cp -r . $out/lib/node_modules/@cspell/${name}/
    '';
  };
in
{
  home.username = "titouancreach";
  home.homeDirectory = "/Users/titouancreach";
  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    btop
    eza
    jq
    nodejs_26 # = .nvmrc of inato-marketplace
    fnm
    gh
    herdr
    yazi
    aria2
    # reMarkable cloud CLI. 0.0.35 fixes every write failing with 400 "invalid root schema"
    # (ddvk/rmapi#75). shortcut: drop this override once the pinned nixpkgs has >= 0.0.35
    (rmapi.overrideAttrs (_: rec {
      version = "0.0.35";
      src = fetchFromGitHub {
        owner = "ddvk";
        repo = "rmapi";
        rev = "v${version}";
        hash = "sha256-mRJH0fQ8e4igR7IwcJdvUhrZDXvpTt/Dac7Pc9p7ITw=";
      };
    }))
    nerd-fonts.jetbrains-mono

    # nightly (0.13.0-dev) from the overlay flake input: native multicursor
    neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default
    ripgrep
    fd
    ast-grep
    tree-sitter

    lua-language-server
    tailwindcss-language-server
    graphql-language-service-cli
    elmPackages.elm-language-server
    elmPackages.elm-format
    oxlint

    stylua
    oxfmt
    cspell
    (cspellDict "dict-medicalterms" "4.1.8" "sha512-MRA/6/KXoAena85lXrv++d0FRZ/j7uqqVQOvjiXfOoLRsChBrJrRAFvx9IRFoXM4uja67sg5QAqzFzzlg3B9gg==")
    markdownlint-cli
  ];

  home.sessionPath = [ "$HOME/Library/pnpm" ];

  home.sessionVariables = {
    EDITOR = "k";
    VISUAL = "k";
    NODE_OPTIONS = "--max_old_space_size=8192";
    # standalone pnpm from inato-marketplace tools/setup (get.pnpm.io)
    PNPM_HOME = "$HOME/Library/pnpm";
    # vim-herdr-navigation : TUI non-vim à qui laisser ctrl+hjkl au lieu de bouger
    # le focus de pane (regex ancrée sur le nom de process en minuscules).
    # fzf s'en sert pour ctrl+j/ctrl+k (item suivant/précédent).
    # Lu par le serveur herdr au démarrage -> `herdr server stop` pour recharger.
    HERDR_NAV_PASSTHROUGH_RE = "^(fzf|lazygit|k9s)$";
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user = {
        name = "Titouan CREACH";
        email = "titouan.creach@gmail.com";
      };
      alias = {
        co = "checkout";
        up = "pull --rebase --autostash";
        graph = "log --graph --oneline";
      };
      branch.autosetupmerge = "always";
      fetch.prune = true;
      core = {
        quotepath = "off";
      };
      init.defaultBranch = "main";
      push.autoSetupRemote = true;
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true;
  };

  # i3-style tiling, one workspace per app. Based on AeroSpace's i3 preset, but
  # workspaces/moves are on ctrl: on the French Mac layout alt+digit and
  # alt+shift+letter type { } [ ] | etc.
  # Keys are physical qwerty positions, so ctrl-1 = the "&" key, alt-z = AZERTY "w".
  programs.aerospace = {
    enable = true;
    launchd.enable = true;
    settings = {
      config-version = 2;
      persistent-workspaces = [ ];
      on-focused-monitor-changed = [ "move-mouse monitor-lazy-center" ];
      # "main" = the macOS main display (the external screen when plugged in)
      # Workspaces 1 (browser) and 4 (Notion) go on the Paris office Dell when plugged in, else main
      workspace-to-monitor-force-assignment = builtins.listToAttrs (
        map (n: { name = toString n; value = "main"; }) (lib.range 1 10)
      ) // {
        "1" = [ "DELL U2518D" "main" ];
        "4" = [ "DELL U2518D" "main" ];
      };
      gaps = {
        inner.horizontal = 8;
        inner.vertical = 8;
        outer = { left = 8; right = 8; top = 8; bottom = 8; };
      };
      mode.main.binding =
        let
          # key "0" -> workspace 10, like i3
          workspaces = [ "1" "2" "3" "4" "5" "6" "7" "8" "9" "0" ];
          ws = k: if k == "0" then "10" else k;
          perWorkspace = f: builtins.listToAttrs (map f workspaces);
        in
        perWorkspace (k: { name = "ctrl-${k}"; value = "workspace ${ws k}"; })
        // perWorkspace (k: { name = "ctrl-shift-${k}"; value = "move-node-to-workspace ${ws k}"; })
        // {
          # ctrl-hjkl stays for vim/herdr pane navigation
          alt-h = "focus --boundaries-action wrap-around-the-workspace left";
          alt-j = "focus --boundaries-action wrap-around-the-workspace down";
          alt-k = "focus --boundaries-action wrap-around-the-workspace up";
          alt-l = "focus --boundaries-action wrap-around-the-workspace right";
          ctrl-alt-h = "move left";
          ctrl-alt-j = "move down";
          ctrl-alt-k = "move up";
          ctrl-alt-l = "move right";

          alt-f = "fullscreen";
          alt-s = "layout v_accordion"; # i3 'layout stacking'
          alt-z = "layout h_accordion"; # i3 'layout tabbed' (mod+w), AZERTY "w" key
          alt-e = "layout tiles horizontal vertical"; # i3 'layout toggle split'
          alt-shift-space = "layout floating tiling"; # i3 'floating toggle'

          alt-tab = "workspace-back-and-forth";
          alt-shift-c = "reload-config";
          alt-r = "mode resize";
          alt-g = "mode service";
        };
      # one-shot actions, like a tmux prefix: alt-g then a key, back to main
      mode.service.binding = {
        esc = "mode main";
        r = [ "flatten-workspace-tree" "mode main" ]; # reset layout
        f = [ "layout floating tiling" "mode main" ];
        backspace = [ "close-all-windows-but-current" "mode main" ];
        h = [ "join-with left" "mode main" ];
        j = [ "join-with down" "mode main" ];
        k = [ "join-with up" "mode main" ];
        l = [ "join-with right" "mode main" ];
      };
      mode.resize.binding = {
        h = "resize width -50";
        j = "resize height +50";
        k = "resize height -50";
        l = "resize width +50";
        enter = "mode main";
        esc = "mode main";
      };
      on-window-detected = [
        { "if".app-id = "company.thebrowser.dia"; run = "move-node-to-workspace 1"; }
        { "if".app-id = "com.google.Chrome"; run = "move-node-to-workspace 1"; }
        { "if".app-id = "com.tinyspeck.slackmacgap"; run = "move-node-to-workspace 3"; }
        { "if".app-id = "notion.id"; run = "move-node-to-workspace 4"; }
        { "if".app-id = "us.zoom.xos"; run = "move-node-to-workspace 5"; }
        { "if".app-id = "com.apple.mail"; run = "move-node-to-workspace 6"; }
        { "if".app-id = "com.apple.iCal"; run = "move-node-to-workspace 6"; }
        { "if".app-id = "com.todoist.mac.Todoist"; run = "move-node-to-workspace 6"; }
        # Tuple's "share part of screen" picker has an empty title: keep it floating
        { "if".app-id = "app.tuple.app"; "if".window-title-regex-substring = "^$"; run = "layout floating"; }
        # AeroSpace guesses Tuple's windows are dialogs and floats them
        { "if".app-id = "app.tuple.app"; run = "layout tiling"; }
      ];
    };
  };

  # weekly launchd job: drop generations older than 7 days, then gc the store
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
  launchd.agents.nix-gc.config = {
    # home-manager passes `options` as one argv on darwin, which nix rejects
    ProgramArguments = lib.mkForce [ "${pkgs.nix}/bin/nix-collect-garbage" "--delete-older-than" "7d" ];
    StandardOutPath = "/tmp/nix-gc.log";
    StandardErrorPath = "/tmp/nix-gc.log";
  };

  programs.starship.enable = true;
  programs.fzf.enable = true;
  programs.zoxide = {
    enable = true;
    options = [ "--cmd j" ];
  };

  programs.zsh = {
    enable = true;
    defaultKeymap = "emacs";
    autocd = true;
    enableCompletion = true;
    history = {
      path = "${config.home.homeDirectory}/.zsh_history";
      size = 50000;
      save = 10000;
      extended = true;
      expireDuplicatesFirst = true;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };
    shellAliases = {
      ls = "eza --icons=auto";
      ll = "eza --icons=auto -la";
      la = "eza --icons=auto -a";
      lt = "eza --icons=auto --tree";
      gco = "git checkout";
    };
    initContent = lib.mkMerge [
      # mkOrder 550 = before compinit
      (lib.mkOrder 550 ''
        fpath=(
          "${dotfiles}/zsh/completions"
          "${config.home.profileDirectory}/share/zsh/site-functions"
          "$HOME/.nix-profile/share/zsh/site-functions"
          $fpath
        )
        if [[ -n "$IN_NIX_SHELL" ]]; then
          for input in ''${=nativeBuildInputs} ''${=buildInputs}; do
            [[ -d "$input/share/zsh/site-functions" ]] && fpath=("$input/share/zsh/site-functions" $fpath)
          done
        fi
      '')
      ''
        # before /usr/bin, otherwise Apple's git/... shadow the nix ones (macOS path_helper reorders)
        export PATH=$HOME/bin:$HOME/.local/bin:$HOME/.nix-profile/bin:/usr/local/bin:$PATH
        setopt hist_verify interactive_comments

        zstyle ':completion:*' menu select
        zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
        zstyle ':completion:*' list-colors '''

        # prefix history search on up/down (what oh-my-zsh did): type "a", press up
        autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
        zle -N up-line-or-beginning-search
        zle -N down-line-or-beginning-search
        bindkey '^[[A' up-line-or-beginning-search    # up
        bindkey '^[OA' up-line-or-beginning-search    # up (app mode)
        bindkey '^[[B' down-line-or-beginning-search  # down
        bindkey '^[OB' down-line-or-beginning-search  # down (app mode)
        bindkey '^[[1;3C' forward-word   # alt+right
        bindkey '^[[1;3D' backward-word  # alt+left
        bindkey '^[[H' beginning-of-line
        bindkey '^[[F' end-of-line
        bindkey '^[[3~' delete-char

        # fnm switches node on cd into a dir with .nvmrc; with no fnm default, nix's node stays the fallback
        eval "$(fnm env --use-on-cd --version-file-strategy=recursive --shell zsh)"

      ''
    ];
  };

  xdg.configFile = {
    # plain `home-manager switch` looks for ~/.config/home-manager/flake.nix
    "home-manager".source = config.lib.file.mkOutOfStoreSymlink dotfiles;
    "nvim".source = outOfStore "nvim-kickstart";
    "nvim-kickstart".source = outOfStore "nvim-kickstart";
    # whole dir linked: custom-shader path is relative to the config file
    "ghostty".source = outOfStore "ghostty";
    # only config.toml is versioned; the rest of ~/.config/herdr is runtime state
    "herdr/config.toml".source = outOfStore "herdr/config.toml";
  };

  home.file = {
    "cspell.json".source = outOfStore "cspell.json";
    # Bark.app (DMG from barkbrowser.com) bundles its CLI but leaves it off PATH; the bark MCP server runs `bark mcp`
    ".local/bin/bark".source = config.lib.file.mkOutOfStoreSymlink "/Applications/Bark.app/Contents/Resources/bark";
    "Code/Inato/inato-marketplace/.claude/skills/tcr-db-connections".source = outOfStore "claude/skills/tcr-db-connections";
    "Code/Inato/inato-marketplace/.claude/skills/tcr-demo-steps".source = outOfStore "claude/skills/tcr-demo-steps";
    "Code/Inato/inato-marketplace/.claude/skills/tcr-write-ticket".source = outOfStore "claude/skills/tcr-write-ticket";
    "Code/Inato/inato-marketplace/.claude/skills/tcr-herdr-dev-servers".source = outOfStore "claude/skills/tcr-herdr-dev-servers";
  };
}
