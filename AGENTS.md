# lf-postgres — agent guide

This is a [pgpm](https://www.npmjs.com/package/pgpm) workspace: PostgreSQL schemas are
developed as versioned modules under `packages/`, each with a `pgpm.plan` and matching
`deploy/`, `revert/`, and `verify/` SQL for every change.

## Skills

Two skills are installed in this repo:

```
.agents/skills/
├── pgpm/                  # migrations: concepts, commands, plan format, dependencies, CI
│   ├── SKILL.md           # start here
│   └── references/
└── constructive-testing/  # database tests with pgsql-test: seeding, transactions, snapshots
    ├── SKILL.md           # start here
    └── references/
```

Read `.agents/skills/pgpm/SKILL.md` before writing SQL or running migrations, and
`.agents/skills/constructive-testing/SKILL.md` before writing or changing a test under
`__tests__/`. Follow their links into `references/` for the task at hand. They are the
source of truth for this workspace's conventions — prefer them over guessing commands or
file layouts.

If your agent does not discover `.agents/skills/` on its own, point it at the `SKILL.md`
files directly, or install the skills wherever your tool expects them:

```sh
npx skills add https://github.com/constructive-io/constructive --skill pgpm --skill constructive-testing
```

## Ground rules

- Every change is a triple: `deploy/<change>.sql`, `revert/<change>.sql`, `verify/<change>.sql`.
- Never hand-edit generated artifacts under `packages/*/sql/` — run `pgpm package`.
- Deploy and revert against a local database, never against anything shared.
- Before starting a database, check for one: if `pg_isready -h localhost -p 5432` already
  answers, the developer runs their own PostgreSQL — use it with the credentials they give
  you (`PGHOST`/`PGPORT`/`PGUSER`/`PGPASSWORD`), and do not stop it or start Docker on top
  of it. Only when nothing is listening: `pgpm docker start`, then `eval "$(pgpm env)"`.
  `pgpm env` prints the Docker defaults, so never run it against a developer's own server.
- The database audit is workspace-level: `pnpm run audit:db` at the root deploys every
  module into an ephemeral database and grades it (`safegres.config.js`). Do not add
  per-module safegres configs or scripts — declare `exposure` and retune gates in the
  root config, and re-run `pnpm run audit:db:baseline` (and commit the result) only when
  deliberately accepting performance findings as debt.
- Never run `pnpm approve-builds`. Install-script decisions live in `pnpm-policy.yaml`;
  edit that and run `pnpm run policy` (see README, "Install scripts").
