# Stops the service, then uninstalls the formula (which also unlinks it).
# The data directory ($(brew --prefix)/var/postgresql@19) is left in place.
if brew list --formula postgresql@19 >/dev/null 2>&1; then
  brew services stop postgresql@19 >/dev/null 2>&1 || true
  brew uninstall --formula postgresql@19
fi
