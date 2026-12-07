import { getConnections, PgTestClient } from 'pgsql-test';

let db: PgTestClient;
let pg: PgTestClient;
let teardown: () => Promise<void>;

beforeAll(async () => {
  ({ pg, db, teardown } = await getConnections());
});

afterAll(async () => {
  await teardown();
});

beforeEach(async () => {
  await pg.beforeEach();
  await db.beforeEach();
});

afterEach(async () => {
  await db.afterEach();
  await pg.afterEach();
});

const append = (source: string, port: string, time: number, value: number) =>
  pg.query('SELECT lf.append($1, $2, $3, $4, 0, $5) AS fresh', ['bank', source, port, time, value]);

describe('lf.events', () => {
  it('logs an event once per tag, so a replay after a restart is a no-op', async () => {
    expect((await append('a1', 'actual', 1000, 50)).rows[0].fresh).toBe(true);
    expect((await append('a1', 'actual', 1000, 50)).rows[0].fresh).toBe(false);
    const { rows } = await pg.query('SELECT count(*)::int AS n FROM lf.events');
    expect(rows[0].n).toBe(1);
  });

  it('reads back in tag order whatever order the federates wrote in', async () => {
    await append('a2', 'actual', 2000, -30);
    await append('a1', 'actual', 1000, 50);
    const { rows } = await pg.query('SELECT source, value::int FROM lf.trace');
    expect(rows).toEqual([
      { source: 'a1', value: 50 },
      { source: 'a2', value: -30 }
    ]);
  });

  it('gives the true balance at any tag by summing the log', async () => {
    await append('a1', 'actual', 1000, 100);
    await append('a2', 'actual', 2000, -30);
    await append('a1', 'actual', 3000, -20);
    const { rows } = await pg.query(
      `SELECT coalesce(sum(value), 0)::int AS balance FROM lf.events WHERE federation = 'bank' AND logical_time <= 2000`
    );
    expect(rows[0].balance).toBe(70);
  });
});
