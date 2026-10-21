# Caskaydia Mono Nerd Font prompt. Loaded from ~/.zshrc.
autoload -Uz add-zsh-hook

_dursun_prompt() {
  local last_status=$?
  local branch git_state git_segment='' remote_segment=''
  if branch=$(command git symbolic-ref --quiet --short HEAD 2>/dev/null) ||
     branch=$(command git rev-parse --short HEAD 2>/dev/null); then
    # Escape prompt sequences in branch names; keep substitutions disabled.
    branch=${branch//\%/%%}
    git_segment=" %F{magenta} ${branch}%f"
    if git_state=$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain --untracked-files=normal 2>/dev/null); then
      [[ -n $git_state ]] && git_segment+=" %F{yellow}●%f"
    fi
  fi
  [[ -n $SSH_CONNECTION ]] && remote_segment='%F{245}%n@%m%f '
  local arrow='%F{green}❯%f'
  (( last_status != 0 )) && arrow="%F{red}❯ ${last_status}%f"
  PROMPT=$'\n'"${remote_segment}%F{cyan} %B%2~%b%f${git_segment}"$'\n'"${arrow} "
}

add-zsh-hook -d precmd _dursun_prompt
add-zsh-hook precmd _dursun_prompt
