---
stereotype: application
id: postgresql-19
name: "PostgreSQL 19"
kind: Service
description: "PostgreSQL 19, object-relational database system (v19, linked)"
tags: [database, sql, server]
dependencies: []
options:
  server: "Start the server (brew services, systemd on Ubuntu)"
homepage: https://www.postgresql.org/
---

# PostgreSQL 19

PostgreSQL 19, object-relational database system (v19, linked).

<https://www.postgresql.org/>

## Notes

- Conflicts with `postgresql-17` and `postgresql-18` on macOS: they all run `brew link`, and their servers use the
  same port. Databases don't move by themselves: dump them with `pg_dumpall` before uninstalling the old one.
- With the `server` option, every update makes sure it runs, as a `brew services` or systemd service. Switching the
  option off doesn't stop it; uninstalling does.
- Ubuntu's package comes from <https://apt.postgresql.org>. It starts a server when it's installed; without the
  option that one is stopped again. With it, you get a superuser with your own name, as Homebrew does.
