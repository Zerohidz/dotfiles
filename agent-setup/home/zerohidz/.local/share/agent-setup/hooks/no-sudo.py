#!/usr/bin/env python3
import json,re,shlex,sys

def executable_sudo(command):
    # Remove literal heredoc bodies so code examples are not shell commands.
    lines=command.splitlines(keepends=True); clean=[]; end=None
    for line in lines:
        if end is not None:
            if line.strip()==end:end=None
            continue
        clean.append(line)
        match=re.search(r"<<-?\s*['\"]?([A-Za-z_][A-Za-z0-9_]*)['\"]?",line)
        if match:end=match.group(1)
    lexer=shlex.shlex(''.join(clean),posix=True,punctuation_chars=';&|()\n')
    lexer.whitespace=' \t\r'; lexer.whitespace_split=True
    at_start=True
    for token in lexer:
        if token and all(c in ';&|()\n' for c in token):at_start=True;continue
        if not at_start:continue
        if token in ['command','exec','env','then','do','!'] or re.match(r'^[A-Za-z_][A-Za-z0-9_]*=',token):continue
        if token=='sudo':return True
        at_start=False
    return False

try:
    data=json.load(sys.stdin);tool=data.get('tool_input') or {}
    command=tool.get('command','') if isinstance(tool,dict) else str(tool)
    if executable_sudo(command):
        print(json.dumps({'hookSpecificOutput':{'hookEventName':'PreToolUse','permissionDecision':'deny','permissionDecisionReason':'Kurulum tercihi: sudo komutları engellidir.'}}))
    else:print('{}')
except (ValueError,TypeError):print('{}')
