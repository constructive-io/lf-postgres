# lf-postgres

<p align="center" width="100%">
  <img height="250" src="https://raw.githubusercontent.com/constructive-io/constructive/refs/heads/main/assets/outline-logo.svg" />
</p>

<p align="center" width="100%">
  <a href="https://github.com/constructive-io/lf-postgres/actions/workflows/ci.yml">
    <img height="20" src="https://github.com/constructive-io/lf-postgres/actions/workflows/ci.yml/badge.svg" />
  </a>
</p>


A Postgres event log for [Lingua Franca](https://lf-lang.org) federations.

Built on the research of the Lingua Franca group at UC Berkeley, led by Edward A. Lee. The
language and the ideas are theirs; see [Credits](#credits).

Reactors append what they see to one table, keyed by Lingua Franca's logical tag rather
than by arrival order. The log then answers, in plain SQL, the questions a distributed
run raises: did every replica see the same state at the same tag, did two runs produce
the same trace, how far did physical time lag logical time.

Postgres only records. Lingua Franca still does all the coordination.

## Start a new project

The quickest way to use this is the
[lf-boilerplates](https://github.com/constructive-io/lf-boilerplates) template: one command
gives you a Lingua Franca federation that logs to Postgres, with the checks and CI already
set up.

```sh
npm install -g pgpm
pgpm init workspace --repo constructive-io/lf-boilerplates
cd my-project
make setup db build verify
```

Using a coding agent? One skill ties it together: how to start a project, log a reactor,
change the schema and test it.

```sh
npx skills add https://github.com/constructive-io/lf-postgres --skill lf-postgres
```

The rest of this page is for running the examples in this repository, or adding the log to
a program you already have.

## What is here

| Path | What it is |
| --- | --- |
| `src/lib/PgEventLog.lf` | C-target reactor: appends each input to `lf.events` at the current tag |
| `src/BankLog.lf` | The [lf-demos](https://github.com/lf-lang/lf-demos/tree/main/federated-decentralized) bank with timestamped connections, logged |
| `src/BankLogActor.lf` | The same bank with physical (actor-style) connections |
| `src/GridLog.lf` | Step 3 of the [2026 hands-on tutorial](https://github.com/lf-lang/lf-tutorial-handson-2026) power grid, logged: managers that wait at most `maxwait` = 100 ms |
| `src/BoundedLog.lf` | `BoundedUnavailability` from [cal-theorem](https://github.com/lf-lang/cal-theorem), ported to current LF syntax and logged |
| `src/check.sql` | Lists the tags where the replicas of a federation disagree, or one logged nothing |
| `src/check-actor.sql` | The same question for physical connections, compared by position instead of tag |
| `packages/lf-postgres` | The schema, as the pgpm module [`@pgpm/lf-postgres`](./packages/lf-postgres), tested with [pgsql-test](https://www.npmjs.com/package/pgsql-test) |

## Run the examples

Needs [`lfc`](https://www.lf-lang.org/docs/installation) 0.13+, CMake, libpq headers
(`libpq-dev` on Debian/Ubuntu), [`pgpm`](https://www.npmjs.com/package/pgpm) and a Postgres
reachable through the standard `PG*` variables.

```sh
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=password
make db build     # deploy the schema with pgpm, compile the federations
make verify       # run the examples; check consistency, determinism, replay and timing in SQL
make run-actor check-actor   # the actor-style bank, and where its replicas disagree
```

`make verify` runs three federations and checks each one's log:

| Federation | What the log shows |
| --- | --- |
| `bank` | Managers that wait as long as needed agree at every tag, and answer about a second late |
| `grid` | Managers that wait at most `maxwait` = 100 ms agree at every tag, and log every balance 100 ms after its tag |
| `bounded` | Two replicas with a 30 ms unavailability bound agree at every tag, and answer every query exactly 30 ms later |

Each is also run twice more: a second run must reproduce the trace, and a run over an
existing log must write nothing new.

## Use it in your own program

Clone this repository into your project's `lf-packages/` directory (or point `LF_PACKAGES`
at its parent), then:

```
import PgEventLog from <lf-postgres>

log = new PgEventLog(federation="bank", source="a1", port="balance")
a.out -> log.in
```

Install the schema into a pgpm workspace with `pgpm install @pgpm/lf-postgres`, or deploy
it from here with `make db`. `PgEventLog` connects with the `PG*` environment variables.

`AccountManager.lf` and `FinitePeriodicSource.lf` are taken from lf-demos, `GridLog.lf` is
adapted from lf-tutorial-handson-2026 and `BoundedLog.lf` from cal-theorem (all BSD 2-Clause).

## Developing

```sh
pnpm install
pnpm test                 # schema tests on pgsql-test
pnpm run audit:db         # security and performance audit of the schema
```

### Auditing

[safegres](https://www.npmjs.com/package/safegres) grades the schema this workspace
deploys on two independent axes — security (grants, RLS, policy coverage and behavior)
and performance (predicates no index can serve, per-row function calls, foreign keys
without a covering index). It runs from the workspace root and needs no configuration
per module: every module under `packages/` is deployed into one ephemeral database and
that catalog is scanned, so a module joins the audit the moment `pgpm init` creates it.

```sh
# Audit: deploys every module into an ephemeral database and scans its catalog
pnpm run audit:db

# Accept today's performance findings as debt, so CI gates only on new ones
pnpm run audit:db:baseline

# Audit a database you already have instead
pnpm exec safegres audit --database your_db
```

The gates and the exposed surface to grade against live in `safegres.config.js`;
the run also writes JSON, markdown and SARIF reports to `safegres-reports/`.
`safegres-perf-baseline.json` starts empty and is committed — it is the accepted
performance debt, and the only audit file that carries state. CI runs the same audit
as a single `Database audit (safegres)` job.

Declaring `exposure` in the config is the first thing worth doing: until the audit
knows which schemas and roles your API reaches it has to assume the whole database
is, and caps the score at the `B` the gate allows.

### Using your own PostgreSQL

`pgpm docker start` is a convenience, not a requirement. If PostgreSQL (17+) is already
running on your machine, point pgpm at it and carry on — nothing else changes:

```sh
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=yourpassword
pgpm admin-users bootstrap --yes   # once: creates the roles pgpm and tests expect
```

Don't run `eval "$(pgpm env)"` in that case: it prints the Docker container's defaults
(`postgres`/`password` on `localhost:5432`) and would overwrite yours. If you want the
Docker container *alongside* an existing server, give it another port and match it:
`pgpm docker start --port 5433` then `export PGPORT=5433`.

### Install scripts

`pnpm install` never asks you to approve build scripts here: every dependency that
wants to run code at install time already has a decision in `pnpm-policy.yaml`. If a
new dependency stops the install with `ERR_PNPM_IGNORED_BUILDS`, add it there — under
`allowBuilds` with a reason if it truly needs its script, or as `false` if it does not —
and run `pnpm run policy`. Don't use `pnpm approve-builds`; it writes outside the
managed block and `pnpm run policy:check` will fail.

### Working with an AI agent

Three skills are installed under `.agents/skills/`:

| Skill | What it covers |
| --- | --- |
| `lf-postgres` | Start here. Routes each job to the right skill, and covers logging a federation with `PgEventLog` and checking the run in SQL by logical tag |
| `pgpm` | pgpm's commands, the deploy/revert/verify pattern, plan files, dependencies and CI |
| `constructive-testing` | Writing database tests with pgsql-test: isolated databases, seeding, transactions, snapshots |

Agents that read `.agents/skills/` (Codex, Cursor, Gemini CLI, opencode, ...) pick them up
automatically; see [AGENTS.md](./AGENTS.md).

For an agent that looks elsewhere — Claude Code reads `.claude/skills/` — either point it
at the `SKILL.md` files directly, or install the skills into the location it expects:

```sh
npx skills add https://github.com/constructive-io/lf-postgres --skill lf-postgres
```

`lf-postgres` is the entry point: it routes each job to the other two and tells the agent
how to fetch them if they are missing.

### Prerequisites

- Node.js 22+
- pnpm
- Docker, or a local PostgreSQL 17+ you have superuser credentials for
- PostgreSQL client tools (`psql`)
- pgpm (`npm install -g pgpm`)

See [Prerequisites](https://constructive.io/learn/quickstart/prerequisites) for detailed setup instructions.

## Credits

The research here is not ours. [Lingua Franca](https://lf-lang.org), the reactor model,
logical time, federated execution and `maxwait` are the work of Edward A. Lee's group at
UC Berkeley and their collaborators in the [lf-lang](https://github.com/lf-lang) community.

The examples in `src/` are adapted from theirs, all BSD 2-Clause:
[lf-demos](https://github.com/lf-lang/lf-demos) (the bank),
[cal-theorem](https://github.com/lf-lang/cal-theorem) (bounded unavailability) and
[lf-tutorial-handson-2026](https://github.com/lf-lang/lf-tutorial-handson-2026) by Chadlia
Jerad (the power grid).

The papers this builds on:

- E. A. Lee, S. Bateni, S. Lin, M. Lohstroh, C. Menard, "[Quantifying and Generalizing the CAP Theorem](https://arxiv.org/abs/2109.07771)", arXiv:2109.07771, 2021.
- E. A. Lee, R. Akella, S. Bateni, S. Lin, M. Lohstroh, C. Menard, "[Consistency vs. Availability in Distributed Cyber-Physical Systems](https://doi.org/10.1145/3609119)", ACM Transactions on Embedded Computing Systems 22(5s), 2023.
- F. Paladino, S. Li, E. A. Lee, "[Maxwait: A Generalized Mechanism for Distributed Time-Sensitive Systems](https://arxiv.org/abs/2601.21146)", arXiv:2601.21146, 2026.
- E. A. Lee, "[Logical Time in Actor Systems](https://ptolemy.berkeley.edu/~eal/publications/LeeTimeAghaFestschriftPreprint2025.pdf)", 2025.
- E. A. Lee, [*Deterministic Concurrency*](https://ptolemy.berkeley.edu/~eal/books/DC/DeterministicConcurrency_Digital_09.pdf), forthcoming from ACM Press.

More at [lf-lang.org/research](https://www.lf-lang.org/research/). If you publish work that
uses Lingua Franca, please cite it as its authors ask in
[CITATION.cff](https://github.com/lf-lang/lingua-franca/blob/master/CITATION.cff).

Constructive's part is the Postgres side only: the event log, [pgpm](https://www.npmjs.com/package/pgpm)
and [pgsql-test](https://www.npmjs.com/package/pgsql-test). This project is independent and
is not affiliated with or endorsed by UC Berkeley or the Lingua Franca project.

## Disclaimer

AS DESCRIBED IN THE LICENSES, THE SOFTWARE IS PROVIDED "AS IS", AT YOUR OWN RISK, AND WITHOUT WARRANTIES OF ANY KIND.

No developer or entity involved in creating this software will be liable for any claims or damages whatsoever associated with your use, inability to use, or your interaction with other users of the code, including any direct, indirect, incidental, special, exemplary, punitive or consequential damages, or loss of profits, cryptocurrencies, tokens, or anything else of value.
