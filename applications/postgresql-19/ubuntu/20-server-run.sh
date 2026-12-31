# With the `server` option; already running is fine
case " $APP_OPTIONS " in
  *" server "*) ;;
  *) return 0 ;;
esac
if ! systemctl is-enabled --quiet postgresql || ! systemctl is-active --quiet postgresql; then
    sudo systemctl enable --now postgresql
fi
# A superuser with my name, and its database, so `psql` just works
user="$(id -un)"
if ! psql -d postgres -c '' 2>/dev/null; then sudo -u postgres createuser --superuser "$user"; fi
if ! psql -c '' 2>/dev/null; then createdb "$user"; fi
