# Contributing

StationCoach is a personal project, and the repository is part of a public catalog. Keep it readable for someone opening it cold.

## Language

Write everything a reader sees in English:

- documentation
- code comments
- identifier names
- commit messages
- user-facing copy in the app and the API
- GitHub issues and pull requests

## Tests

From the repository root:

```bash
make test
```

`make test-core` runs the coaching engine. `make test-server` runs the API. Change the engine and the catalog together: `shared/routines.json` is the only copy of the routines, and both sides load it.

## What not to commit

Signing keys (`.p8`, `.p12`), provisioning profiles, and session logs under `server/data/` stay off the repository. TestFlight setup is in [docs/testflight.md](docs/testflight.md).
