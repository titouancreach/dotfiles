---
name: tcr-db-connections
description: Connection strings for the Inato marketplace Postgres databases (local, staging, demo, production). Use when a question needs real data or persistence state, when running SQL or psql against an environment, or when the user mentions local, staging, demo or prod data.
---

# Inato database connections

## Environments

| Env | How to get the URL | Tunneled |
|---|---|---|
| local | `postgresql://postgres:postgres@localhost/inato_marketplace` | no |
| staging | `security find-generic-password -s inato-db-staging -w` | yes, port 6001 |
| demo | `security find-generic-password -s inato-db-demo -w` | yes, port 6004 |
| prod | `security find-generic-password -s inato-db-prod -w` | yes, port 6003 |

Passwords live only in the macOS Keychain. Never print a full URL, never write it to a file, never paste it in a PR, ticket or chat message.

## Quick start

```bash
psql "$(security find-generic-password -s inato-db-staging -w)" -c 'select count(*) from site'
```

## Workflow

1. Pick the environment the user asked about. If unclear, ask; never default to prod.
2. For staging, demo and prod, check the tunnel first:
   `pg_isready -h localhost -p <port>`
3. If the tunnel is down, STOP and ask the user to open the tunnel for that environment. Do not try to open it yourself.
4. Run the query with `psql "$(security find-generic-password -s inato-db-<env> -w)"`.

## Rules

- **prod is read-only.** Only `select`. No `insert`, `update`, `delete`, DDL, or long-running queries. Add `limit` to exploratory queries.
- Staging and demo writes need explicit user approval first.
- Query results may contain PHI on prod: follow `docs/working_with_phi.md` in the marketplace repo, and show aggregates or ids rather than patient rows.
- If a Keychain entry is missing, ask the user to run:
  `! security add-generic-password -U -a "$USER" -s inato-db-<env> -w`
