# https://www.postgresql.org/download/linux/ubuntu/
new=""
[ -x /usr/lib/postgresql/19/bin/postgres ] || new=1
apt_install_from pgdg apt.postgresql.org.asc \
    https://www.postgresql.org/media/keys/ACCC4CF8.asc \
    "https://apt.postgresql.org/pub/repos/apt $(. /etc/os-release; echo $VERSION_CODENAME)-pgdg main" \
    postgresql-19
case " $APP_OPTIONS " in
  *" server "*) ;;
  *) if [ -n "$new" ]; then sudo systemctl disable --now postgresql; fi ;;
esac
