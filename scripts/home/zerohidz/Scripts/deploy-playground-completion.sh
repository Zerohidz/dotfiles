# deploy-playground.sh için branch-name tab completion.
# Kullanım: source bu dosyayı ~/.bashrc içinde.
_deploy_playground_completion() {
  local cur prev
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD-1]}"

  if [[ "$cur" == -* ]]; then
    COMPREPLY=($(compgen -W "--backend-only --frontend-only" -- "$cur"))
    return
  fi

  if [[ $COMP_CWORD -eq 1 ]]; then
    local branches
    branches=$(git branch -a --format='%(refname:short)' 2>/dev/null | sed 's#^origin/##' | sort -u)
    COMPREPLY=($(compgen -W "$branches" -- "$cur"))
  fi
}

complete -F _deploy_playground_completion deploy-playground.sh
complete -F _deploy_playground_completion deploy-playground
