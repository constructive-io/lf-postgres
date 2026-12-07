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

**🛠 Built by the [Constructive](https://constructive.io) team — creators of modular Postgres tooling for secure, composable backends. If you like our work, contribute on [GitHub](https://github.com/constructive-io).**

## Disclaimer

AS DESCRIBED IN THE LICENSES, THE SOFTWARE IS PROVIDED "AS IS", AT YOUR OWN RISK, AND WITHOUT WARRANTIES OF ANY KIND.

No developer or entity involved in creating this software will be liable for any claims or damages whatsoever associated with your use, inability to use, or your interaction with other users of the code, including any direct, indirect, incidental, special, exemplary, punitive or consequential damages, or loss of profits, cryptocurrencies, tokens, or anything else of value.
