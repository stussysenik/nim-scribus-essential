# PocketBase — auth + blobs + snapshots

PocketBase is **demoted** in this architecture (DESIGN.md §4): it does NOT relay
CRDT updates (the Nim native server does). Its jobs:

- **auth** — accounts, sessions, OAuth providers
- **blobs** — image/asset files referenced by `Image` nodes (`assetId`)
- **snapshots** — periodic Automerge document snapshots + share metadata

## Run

```bash
../scripts/bootstrap.sh   # downloads the pocketbase binary here
./pocketbase serve        # admin UI at http://127.0.0.1:8090/_/
```

## Planned collections

| Collection  | Fields (sketch) |
|-------------|-----------------|
| `users`     | (built-in auth) |
| `documents` | owner, title, created, updated |
| `snapshots` | document(rel), automergeBlob(file), seq, created |
| `assets`    | document(rel), file, width, height, kind |
| `shares`    | document(rel), role(view/edit), token |

Migrations will live in `pb_migrations/` once collections are finalized.
