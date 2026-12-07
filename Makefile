# Needs: lfc, cmake, libpq headers, pgpm, and a Postgres reachable through the PG* variables.
DB ?= lfdemo
export PGDATABASE = $(DB)

.PHONY: db build run run-actor reset check check-actor verify test

db:
	createdb $(DB) 2>/dev/null || true
	pgpm deploy --database $(DB) --package lf-postgres --yes

build:
	lfc src/BankLog.lf
	lfc src/BankLogActor.lf
	lfc src/GridLog.lf
	lfc src/BoundedLog.lf

run:
	./bin/BankLog

# Physical connections tag messages on arrival, so every run has its own tags: start clean.
run-actor:
	psql -qc "DELETE FROM lf.events WHERE federation = 'bank-actor'"
	./bin/BankLogActor

reset:
	psql -qc "DELETE FROM lf.events WHERE federation = 'bank'"

# Fails unless the bank logged events and both managers agree at every tag.
check:
	@psql -v federation=bank -f src/check.sql
	@test "$$(psql -Atc "SELECT count(*) > 0 FROM lf.events WHERE federation = 'bank'")" = t
	@test -z "$$(psql -At -v federation=bank -f src/check.sql)"

check-actor:
	@psql -v federation=bank-actor -f src/check-actor.sql

# The claims the examples make, each checked against the log of a real run.
verify:
	bash scripts/verify.sh

test:
	pnpm -r test
