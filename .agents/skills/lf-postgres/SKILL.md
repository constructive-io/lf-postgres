---
name: lf-postgres
description: Log a Lingua Franca federation to Postgres with the PgEventLog reactor and check the run in SQL by logical tag. Use when asked to "log a reactor to Postgres", "add PgEventLog", "check replicas agree", "verify determinism or replay of a federation", "measure lag or maxwait", or when a Lingua Franca program that imports lf-postgres fails to compile, link or finish.
compatibility: Lingua Franca C target (lfc 0.13.0), libpq, CMake, PostgreSQL 14+, pgpm
metadata:
  author: constructive-io
  version: "0.1.0"
---

# lf-postgres

A Postgres event log for [Lingua Franca](https://lf-lang.org) federations. Reactors append
what they see to one table, keyed by the logical tag. Postgres only records: Lingua Franca
does all the coordination, and the order rows arrive in means nothing.

- Source and worked examples: https://github.com/constructive-io/lf-postgres
- Schema on npm: `@pgpm/lf-postgres`
- Project template: `pgpm init workspace --repo constructive-io/lf-boilerplates`

## The schema

Installed with `pgpm install @pgpm/lf-postgres` and deployed with
`pgpm deploy --database <db> --package <your-module> --yes` (`--package` is required when
not interactive).

| Object | Purpose |
| --- | --- |
| `lf.events` | One row per event. Primary key `(federation, source, port, logical_time, microstep)`. Also `value bigint`, `payload jsonb`, `physical_time`, `recorded_at`. Times are nanoseconds since the federation started. |
| `lf.append(federation, source, port, logical_time, microstep, value, physical_time)` | Inserts an event. Returns `false` when that tag was already logged, so a replay writes nothing. |
| `lf.trace` | Events in tag order with `lag_ns` = physical time minus logical time. |

## Logging from a reactor

`PgEventLog` (C target) appends each input to `lf.events` at the current tag.

```lf
target C {
  coordination: decentralized
}

import PgEventLog from <lf-postgres>

reactor LoggedReplica(name: string = "r") {
  input in: int
  log = new PgEventLog(federation="main", source=name, port="balance")
  in -> log.in
}
```

- `federation` names the run, `source` names the replica, `port` names what is logged.
  Replicas that should agree share `federation` and `port` and differ in `source`.
- The input is an `int`. One `PgEventLog` per logged output.
- It connects with the standard `PG*` environment variables (`PGHOST`, `PGPORT`, `PGUSER`,
  `PGPASSWORD`, `PGDATABASE`) and exits with the Postgres error if it cannot connect or
  the `lf` schema is not deployed.
- `import ... from <lf-postgres>` resolves through the project's `lf-packages/lf-postgres`
  directory (a clone of the repository) or `LF_PACKAGES`. Inside the lf-postgres
  repository itself, import `"lib/PgEventLog.lf"`.

### libpq.cmake

`PgEventLog.lf` declares `cmake-include: ["libpq.cmake"]`. That file sits beside it in
`src/lib/` and links libpq with `find_package(PostgreSQL REQUIRED)`.

- Keep `libpq.cmake` next to `PgEventLog.lf`; a path into a subdirectory fails with
  `TargetResourceNotFoundException`.
- `Could NOT find PostgreSQL` means the libpq headers are missing: install `libpq-dev`
  (Debian/Ubuntu) or `libpq` (Homebrew).

## Checking a run in SQL

Always compare by logical tag `(logical_time, microstep)`, never by `recorded_at` or row
order.

**Consistency**: tags where replicas logged different values, or one logged nothing. Zero
rows means they agree.

```sql
WITH sources AS (
  SELECT port, count(DISTINCT source) AS n
  FROM lf.events WHERE federation = 'main' GROUP BY port
)
SELECT e.port, e.logical_time, e.microstep,
       jsonb_object_agg(e.source, e.value ORDER BY e.source) AS logged
FROM lf.events e JOIN sources s USING (port)
WHERE e.federation = 'main'
GROUP BY e.port, e.logical_time, e.microstep, s.n
HAVING count(DISTINCT e.value) > 1 OR count(DISTINCT e.source) < s.n;
```

This cannot see a replica that logged nothing at all, so also assert the number of
distinct sources. In lf-postgres this query is `src/check.sql`; a project made from
lf-boilerplates has it as the view `checks.disagreements`.

**Determinism**: hash the trace, delete the federation's rows, run again, compare.

```sql
SELECT md5(string_agg(format('%s|%s|%s|%s', logical_time, microstep, source, value), ','
           ORDER BY logical_time, microstep, source))
FROM lf.events WHERE federation = 'main';
```

**Replay**: run again without deleting. The row count and the hash must not change.

**Timing**: `lf.trace.lag_ns` is how long after its tag an event was logged. A federate
that waits `maxwait` logs at least that late; assert a lower and an upper bound.

```sql
SELECT source, round(min(lag_ns) / 1e6, 1) AS min_ms, round(max(lag_ns) / 1e6, 1) AS max_ms
FROM lf.trace WHERE federation = 'main' GROUP BY source;
```

`make verify` runs all of these (`scripts/verify.sh`). Always stop on SQL errors
(`psql -v ON_ERROR_STOP=1`): a failed reset otherwise leaves the old trace in place and
the checks compare it with itself.

## Gotchas

- **Federations that stall on lfc 0.13.0.** With `coordination: decentralized`, a federate
  that should not wait for its inputs needed an explicit `@maxwait(0 s)` in our runs.
  Without it the tutorial power grid printed nothing and the bounded-unavailability
  example stopped after its first tag. Put `@maxwait(0 s)` on those instantiations, and
  the real bound (for example `@maxwait(100 ms)`) on the federates that must wait.
- **Timeout on a period boundary.** An event scheduled past the timeout is never logged.
  If a query fires every 100 ms and is answered 30 ms later, a `3 s` timeout drops the
  last answer; stop between periods (`2950 ms`).
- **Leftover federates.** A run that was interrupted leaves `federate__*` and `RTI`
  processes behind, and the next run then drops messages. Kill them before rerunning.
- **Time arithmetic in parameters.** `timer t(500 ms + offset, 3 s)` does not parse; pass
  the whole time as a parameter.
- **Actor-style (physical) connections** do not share tags across replicas, so the
  consistency query does not apply to them. Compare by position (`src/check-actor.sql`)
  and treat the result as an observation, not a test.
- **Generated directories** `bin/`, `src-gen/`, `fed-gen/`, `include/` and the fetched
  `lf-packages/` are never edited or committed.
