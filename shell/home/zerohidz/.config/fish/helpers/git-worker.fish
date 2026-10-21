set -l output $argv[1]
set -l branch (command git symbolic-ref --quiet --short HEAD 2>/dev/null)
or set branch (command git rev-parse --short HEAD 2>/dev/null)
set -l dirty 0
if test -n "$branch"
    set -l changes (GIT_OPTIONAL_LOCKS=0 command git status --porcelain --untracked-files=normal 2>/dev/null | string collect)
    test -n "$changes"; and set dirty 1
end
begin
    printf 'set -g __dursun_git_branch %s\n' (string escape -- "$branch")
    printf 'set -g __dursun_git_dirty %s\n' $dirty
end > "$output.part"
command mv "$output.part" "$output"
