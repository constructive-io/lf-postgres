# lf-postgres

<p align="center" width="100%">
  <img height="250" src="https://raw.githubusercontent.com/constructive-io/constructive/refs/heads/main/assets/outline-logo.svg" />
</p>

<p align="center" width="100%">
  <a href="https://github.com/constructive-io/lf-postgres/actions/workflows/ci.yml">
    <img height="20" src="https://github.com/constructive-io/lf-postgres/actions/workflows/ci.yml/badge.svg" />
  </a>
   <a href="https://www.npmjs.com/package/@pgpm/lf-postgres"><img height="20" src="https://img.shields.io/github/package-json/v/constructive-io/lf-postgres?filename=packages%2Flf-postgres%2Fpackage.json"/></a>
</p>

Tag-keyed Postgres event log for [Lingua Franca](https://lf-lang.org) federations.

Built on the research of the Lingua Franca group at UC Berkeley, led by Edward A. Lee. The
language and the ideas are theirs; see [Credits](#credits).

```sh
pgpm install @pgpm/lf-postgres
pgpm deploy --database your_db --createdb --package your-module --yes
```

| Object | Purpose |
| --- | --- |
| `lf.events` | One row per event, primary key `(federation, source, port, logical_time, microstep)` |
| `lf.append(...)` | Inserts an event; returns `false` when that tag was already logged, so replays are no-ops |
| `lf.trace` | Events in tag order with `lag_ns`, physical minus logical time |

The reactor that writes to it lives in the [repository root](https://github.com/constructive-io/lf-postgres).

Starting a new project? `pgpm init workspace --repo constructive-io/lf-boilerplates` sets up
a Lingua Franca federation with this module already installed; see
[lf-boilerplates](https://github.com/constructive-io/lf-boilerplates).

## Developing

This module was generated with `pgpm init`. For a complete guide on creating and testing database modules, see [Creating Your First Module](https://constructive.io/learn/modular-postgres/creating-first-module).

```sh
# Install dependencies
pnpm install

# Run tests
pnpm test

# Run tests in watch mode
pnpm test:watch

# Deploy to a database
pgpm deploy --database your_db --createdb --package your-module --yes
```

## Auditing

The workspace audits this module's schema together with every other module in
`packages/`, from the workspace root — there is nothing to configure here:

```sh
# From the workspace root: deploys every module into an ephemeral database and
# scans its catalog (security + performance grades)
pnpm run audit:db
```

The gates and the exposed surface to grade against live in the workspace's
`safegres.config.js`; see the workspace README for the rest.

## Credits

The research here is not ours. [Lingua Franca](https://lf-lang.org), the reactor model,
logical time, federated execution and `maxwait` are the work of Edward A. Lee's group at
UC Berkeley and their collaborators in the [lf-lang](https://github.com/lf-lang) community.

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
