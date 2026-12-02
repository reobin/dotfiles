claude() {
  local extra=~/.claude/private-settings.json
  if [[ -r $extra && ${@[(Ie)$extra]} -eq 0 ]]; then
    command claude --settings "$extra" "$@"
  else
    command claude "$@"
  fi
}
