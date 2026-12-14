# ~/.config/zsh/.zshrc — loaded because ~/.zshenv sets ZDOTDIR here.
# Layout mirrors dot_config/fish: this file is the zsh equivalent of
# fish's config.fish + functions/*.fish + conf.d/*.fish combined.

# The pnpm installer replaces this symlink with a copy when it appends to
# $ZDOTDIR/.zshrc, after which repo edits silently stop taking effect.
[[ -L ${ZDOTDIR:-$HOME}/.zshrc ]] || print -u2 \
  "zenix: ${ZDOTDIR:-$HOME}/.zshrc is a copy, not a symlink -- run: ln -sfn $HOME/build/zenix/zsh/.zshrc ${ZDOTDIR:-$HOME}/.zshrc"

# --- distro base (was ~/.zshrc, stock Manjaro default) ---
USE_POWERLINE="true"
HAS_WIDECHARS="false"
if [[ -e /usr/share/zsh/manjaro-zsh-config ]]; then
  source /usr/share/zsh/manjaro-zsh-config
fi

alias c='clear'
alias elah='eza -lah'
alias ff='fastfetch'
alias g='git'
alias gb='git branch'
alias gco='git checkout'          
alias gc='git add . && git commit -m'
alias gdf='git diff'
alias glog='git log'
alias gp='git push origin'
alias gpl='git pull origin'
alias gs='git status'
alias r='rm -rf'
alias t='eza --tree --icons=auto'
alias v='nvim'

# tmux-sessionizer is a script on PATH (zsh/tmux-sessioniser.sh, linked to
# ~/.local/bin/tmux-sessionizer). It used to be a function here; a function of
# the same name would shadow the script, so it was removed rather than renamed.
# Search paths live in zsh/tmux-sessionizer.conf.

tmux-attach-session() { tmux ls
  echo -n 'Attach session: '
  read session
  tmux attach -t "$session"
}

bindkey -s '^f' 'tmux-sessionizer\n'
bindkey -s '^a' 'tmux-attach-session\n'
bindkey -s '^l' 'tmux ls\n'
bindkey -s '^q' 'tmux detach\n'

command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# --- pnpm ---
# pnpm's installer puts its shims in $PNPM_HOME/bin; older layouts put them
# directly in $PNPM_HOME. Add whichever exist. Prepended in this order so the
# newer bin/ layout ends up ahead of the legacy one in PATH.
export PNPM_HOME="$HOME/.local/share/pnpm"
for _pnpm_dir in "$PNPM_HOME" "$PNPM_HOME/bin"; do
  [[ -d $_pnpm_dir ]] || continue
  case ":$PATH:" in
    *":$_pnpm_dir:"*) ;;
    *) export PATH="$_pnpm_dir:$PATH" ;;
  esac
done
unset _pnpm_dir

# --- opencode ---
if [[ -d $HOME/.opencode/bin ]]; then
  case ":$PATH:" in
    *":$HOME/.opencode/bin:"*) ;;
    *) export PATH="$HOME/.opencode/bin:$PATH" ;;
  esac
fi

# --- deno (was conf.d/deno.fish) ---
[[ -f "$HOME/.deno/env" ]] && source "$HOME/.deno/env"

# --- rustup/cargo (was conf.d/rustup.fish) ---
[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

# --- misc (was in fish_variables) ---
export VIRTUAL_ENV_DISABLE_PROMPT=true
export SHARP_IGNORE_GLOBAL_LIBVIPS=1

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="dstufft"
plugins=(git eza fzf golang node nvm pip python rust)

source $ZSH/oh-my-zsh.sh

# --- eza in place of ls ----------------------------------------------------
# Declared after oh-my-zsh, not up with the other aliases: sourcing it defines
# its own ls/l/la/ll, so anything set earlier is silently overwritten here.
#
# --icons=auto emits glyphs only when stdout is a terminal, so piping ls into
# something still yields plain names. `command ls` reaches coreutils.
alias ls='eza --group-directories-first --icons=auto'
alias ll='eza -l  --group-directories-first --icons=auto --git'
alias la='eza -la --group-directories-first --icons=auto --git'
alias l='eza -la --group-directories-first --icons=auto --git'
alias lt='eza --tree --level=2 --group-directories-first --icons=auto'

# --- fzf -------------------------------------------------------------------
# Appearance lives in fzf/fzfrc so it can carry comments; only behaviour and
# the per-keybinding previews are set here.
export FZF_DEFAULT_OPTS_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/fzf/fzfrc"

export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'

# eza and fd colour their own output through the terminal's 16 ANSI slots,
# which ghostty maps to the Xcode palette -- so previews match without either
# tool needing a theme of its own.
export FZF_CTRL_T_OPTS="
  --prompt='   '
  --preview='[ -d {} ] && eza --tree --level=2 --color=always {} || head -200 {}'
  --preview-window=right,55%,border-left
"

export FZF_ALT_C_OPTS="
  --prompt='   '
  --preview='eza --tree --level=2 --color=always {}'
  --preview-window=right,55%,border-left
"

export FZF_CTRL_R_OPTS="
  --prompt='   '
  --preview='echo {}'
  --preview-window=down,3,wrap,border-top
"

source <(fzf --zsh)

if [[ -f $ZSH/custom/plugins/fzf-tab/fzf-tab.plugin.zsh ]]; then
  zstyle -d ':completion:*:*:*:*:*' menu
  zstyle ':completion:*' menu no
  zstyle ':completion:*:descriptions' format '[%d]'
  zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
  zstyle ':fzf-tab:*' use-fzf-default-opts yes
  zstyle ':fzf-tab:*' switch-group '<' '>'
  zstyle ':fzf-tab:complete:(cd|z|__zoxide_z):*' fzf-preview 'eza --tree --level=2 --color=always $realpath'
  source $ZSH/custom/plugins/fzf-tab/fzf-tab.plugin.zsh
fi

_zsh_plugins=/usr/share/zsh/plugins

[[ -f $_zsh_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source $_zsh_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

[[ -f $_zsh_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
  source $_zsh_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

unset _zsh_plugins
