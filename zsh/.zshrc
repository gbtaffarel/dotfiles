export COLORTERM=truecolor
export SHELL=/usr/bin/zsh
typeset -U path
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
export LD_LIBRARY_PATH="$HOME/.local/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Histórico (persistente e compartilhado entre sessões, equivalente ao Bash)
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt INTERACTIVE_COMMENTS

# Autocompletar interativo com cores e busca case-insensitive (equivalente ao menu do ble.sh)
mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
autoload -Uz compinit
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-$ZSH_VERSION"

zstyle ':completion:*' menu no
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*:git-(checkout|switch|merge|rebase|branch):*' sort false
if command -v dircolors >/dev/null 2>&1; then
	eval "$(dircolors -b)"
	zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
fi

# Previews do fzf-tab para diretórios e branches Git
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'exa -1 --icons --color=always $realpath'
zstyle ':fzf-tab:complete:git-(checkout|switch|merge|rebase|branch):*' fzf-preview \
	'git log --oneline --graph --date=short --color=always -n 15 $word 2>/dev/null || exa -1 --icons --color=always $realpath'

# Atalhos de teclado padrão Readline/Bash (/etc/inputrc) + busca no histórico com setas
bindkey -e

autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search

bindkey '^H'      backward-kill-word
bindkey '\e[3;5~' kill-word
bindkey '\e[1;5C' forward-word
bindkey '\e[1;5D' backward-word
bindkey '\e[5C'   forward-word
bindkey '\e[5D'   backward-word
bindkey '\e[1~'   beginning-of-line
bindkey '\e[4~'   end-of-line
bindkey '\e[H'    beginning-of-line
bindkey '\e[F'    end-of-line
bindkey '\eOH'    beginning-of-line
bindkey '\eOF'    end-of-line
bindkey '\e[3~'   delete-char
bindkey '\e[A'    up-line-or-beginning-search
bindkey '\e[B'    down-line-or-beginning-search
bindkey '\eOA'    up-line-or-beginning-search
bindkey '\eOB'    down-line-or-beginning-search

zmodload zsh/terminfo 2>/dev/null
[[ -n "${terminfo[khome]}" ]] && bindkey -- "${terminfo[khome]}" beginning-of-line
[[ -n "${terminfo[kend]}" ]]  && bindkey -- "${terminfo[kend]}"  end-of-line
[[ -n "${terminfo[kich1]}" ]] && bindkey -- "${terminfo[kich1]}" overwrite-mode
[[ -n "${terminfo[kbs]}" ]]   && bindkey -- "${terminfo[kbs]}"   backward-delete-char
[[ -n "${terminfo[kdch1]}" ]] && bindkey -- "${terminfo[kdch1]}" delete-char
[[ -n "${terminfo[kcuu1]}" ]] && bindkey -- "${terminfo[kcuu1]}" up-line-or-beginning-search
[[ -n "${terminfo[kcud1]}" ]] && bindkey -- "${terminfo[kcud1]}" down-line-or-beginning-search
[[ -n "${terminfo[kcub1]}" ]] && bindkey -- "${terminfo[kcub1]}" backward-char
[[ -n "${terminfo[kcuf1]}" ]] && bindkey -- "${terminfo[kcuf1]}" forward-char
[[ -n "${terminfo[kpp]}" ]]   && bindkey -- "${terminfo[kpp]}"   beginning-of-buffer-or-history
[[ -n "${terminfo[knp]}" ]]   && bindkey -- "${terminfo[knp]}"   end-of-buffer-or-history
[[ -n "${terminfo[kcbt]}" ]]  && bindkey -- "${terminfo[kcbt]}"  reverse-menu-complete

# Título da janela do terminal (mesmo padrão de /etc/bash.bashrc)
autoload -Uz add-zsh-hook
_set_terminal_title() {
	case "$TERM" in
		Eterm*|alacritty*|aterm*|foot*|gnome*|kitty*|konsole*|kterm*|putty*|rxvt*|tmux*|xterm*)
			print -Pn "\e]0;%n@%m:%~\a"
			;;
	esac
}
add-zsh-hook precmd _set_terminal_title

# Aliases (espelhados do ~/.bashrc)
alias ls='exa --icons --group-directories-first'
alias ll='ls -l --changed -s changed'
alias la='ls -a --changed -s changed'
alias lla='ls -la --changed -s changed'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias grep='grep --color=auto'
alias bye='shutdown -P now'
alias py='venv/bin/python3.14'
alias ir='linux-enable-ir-emitter run'
alias obsidian-sync='/usr/bin/flock -w 1800 /tmp/rclone-bisync.lock /usr/sbin/rclone bisync --track-renames /home/gabriel/Documentos/ECP/ gdrive:ECP --exclude-from /home/gabriel/Documentos/ECP/.exclude.txt --log-file=/home/gabriel/rclone.log -v'
alias search='yay -Ss'
alias code='antigravity-ide'
alias zat='zathura --fork'
alias ff='fastfetch'
alias ssh='kitten ssh'

# agiliza a compilação com pandoc para PDF
pdoc() {
	# Pega o nome do arquivo, tira a extensão .md e adiciona .pdf
	local output="${1%.md}.pdf"
	pandoc "$1" -o "$output" && zathura "$output" &
}
ppdoc() {
	local output="${1%.md}.pdf"
	pandoc "$1" -t beamer -o "$output" &
	zathura "$output" &
}

# Compilar, rodar no RARS e despejar todos os registradores em decimal
rars_run() {
	if [ -z "$1" ]; then
		echo "Erro: Forneça um arquivo .asm. Exemplo: rars_run parametros.asm"
		return 1
	fi

	local rars_path="$HOME/Documentos/rars/rars.jar"

	if [ ! -f "$rars_path" ]; then
		echo "Erro: rars.jar não encontrado em $rars_path"
		return 1
	fi

	# nc: modo headless | dec: força exibição em decimal
	# Listamos todos os 32 registradores inteiros para o dump final
	java -jar "$rars_path" nc dec "$1" \
		zero ra sp gp tp t0 t1 t2 s0 s1 a0 a1 a2 a3 a4 a5 a6 a7 s2 s3 s4 s5 s6 s7 s8 s9 s10 s11 t3 t4 t5 t6
}

tablet() {
  adb connect <100.116.192.25>:"$1" && scrcpy -s <100.116.192.25>:"$1"
}

# Completion do Dart CLI (se existir)
[[ -f "$HOME/.config/.dart-cli-completion/zsh-config.zsh" ]] && . "$HOME/.config/.dart-cli-completion/zsh-config.zsh"

# Ferramentas, prompt Starship e cores Pywal
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh)
eval "$(zoxide init zsh)"
[[ "$TERM" != "dumb" ]] && eval "$(starship init zsh)"
[[ -t 1 && -r ~/.cache/wal/sequences ]] && (cat ~/.cache/wal/sequences &)

# Plugins (fzf-tab antes de autosuggestions e syntax-highlighting)
[[ -f /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh ]] && \
	source /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
	source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
	source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
