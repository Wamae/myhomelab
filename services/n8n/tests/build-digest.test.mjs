// Tests for the "Build digest" code node of the news digest workflow.
// Run: cd services/n8n/tests && npm install && node --test   (or: just test-n8n)
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { DateTime } from 'luxon';

const workflow = JSON.parse(readFileSync(new URL('../workflows/news-digest.json', import.meta.url), 'utf8'));
const jsCode = workflow.nodes.find((n) => n.name === 'Build digest').parameters.jsCode;
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
const body = new AsyncFunction('$', '$input', 'DateTime', jsCode);

const news = { sections: [{ topic: 'AI', items: [{ title: 'Headline', link: 'https://example.com/a' }] }], failed: [] };
const scores = { matches: [] };
const down = { error: { message: 'The service refused the connection' } };

const task = (title, extra = {}) => ({ title, due_date: null, priority: 0, ...extra });
const agenda = (parts = {}) => {
  const a = { date: '2027-03-10', timezone: 'Africa/Nairobi', overdue: [], due: [], scheduled: [], done: [], habits: [], ...parts };
  a.counts = {
    overdue: a.overdue.length, due: a.due.length, scheduled: a.scheduled.length, done: a.done.length,
    habits: a.habits.length, habits_done: a.habits.filter((h) => h.state === 'done').length,
  };
  return a;
};

// Run the code node at a fixed Nairobi hour, wired like n8n: $input is the previous node (MaishaOS tomorrow).
async function run({ hour, today, tomorrow }) {
  const fixed = DateTime.fromISO(`2027-03-10T${String(hour).padStart(2, '0')}:00:00`, { zone: 'Africa/Nairobi' });
  const stubLuxon = { now: () => fixed, fromISO: (...a) => DateTime.fromISO(...a) };
  const byName = {
    'Collect news': news, 'Football scores': scores,
    'MaishaOS today': today, 'MaishaOS tomorrow': tomorrow,
  };
  const $ = (name) => ({ first: () => ({ json: byName[name] }) });
  const out = await body($, { first: () => ({ json: tomorrow }) }, stubLuxon);
  return out.map((o) => o.json.text).join('\n\n');
}

test('morning shows overdue, due, planned and habits', async () => {
  const today = agenda({
    overdue: [task('Pay rent', { due_date: '2027-03-08', priority: 3 })],
    due: [task('Call the bank', { priority: 2 })],
    scheduled: [task('Plan the week', { priority: 1 })],
    habits: [{ name: 'Read', state: 'open' }, { name: 'Run', state: 'done' }],
  });
  const text = await run({ hour: 7, today, tomorrow: agenda() });
  assert.match(text, /📅 <b>Today<\/b>/);
  assert.match(text, /Overdue/);
  assert.match(text, /‼️ Pay rent/);
  assert.match(text, /❗ Call the bank/);
  assert.match(text, /Planned/);
  assert.match(text, /• Plan the week/);
  assert.match(text, /Habits<\/i> 1\/2/);
  assert.match(text, /Read/);
  assert.doesNotMatch(text, /Done today/);
  assert.doesNotMatch(text, /Tomorrow<\/b>/);
  assert.ok(text.indexOf('Today') < text.indexOf('Scores'), 'MaishaOS block comes before scores');
  assert.match(text, /PMP study topic/, 'the live PMP block is kept');
  assert.ok(text.indexOf('Morning digest') < text.indexOf('Today'), 'header comes first');
});

test('evening shows what was done and what is tomorrow', async () => {
  const today = agenda({
    done: [task('Send invoice')],
    habits: [{ name: 'Read', state: 'done' }, { name: 'Run', state: 'open' }],
  });
  const tomorrow = agenda({
    overdue: [task('Pay rent', { due_date: '2027-03-08' })],
    due: [task('Call the bank')],
    scheduled: [task('Plan the week')],
    habits: [{ name: 'Read', state: 'upcoming' }, { name: 'Run', state: 'upcoming' }, { name: 'Walk', state: 'upcoming' }],
  });
  const text = await run({ hour: 19, today, tomorrow });
  assert.match(text, /✅ <b>Done today<\/b>/);
  assert.match(text, /• Send invoice/);
  assert.match(text, /1\/2 done/);
  assert.match(text, /📅 <b>Tomorrow<\/b>/);
  assert.match(text, /Call the bank/);
  assert.match(text, /Plan the week/);
  assert.match(text, /Still overdue/);
  assert.match(text, /Pay rent/);
  assert.match(text, /3 habits scheduled/);
  assert.doesNotMatch(text, /📅 <b>Today<\/b>/);
});

test('an empty morning says nothing is planned', async () => {
  const text = await run({ hour: 7, today: agenda(), tomorrow: agenda() });
  assert.match(text, /📅 <b>Today<\/b>/);
  assert.match(text, /• <i>Nothing planned<\/i>/);
});

test('an empty evening says nothing was marked done', async () => {
  const text = await run({ hour: 19, today: agenda(), tomorrow: agenda() });
  assert.match(text, /• <i>Nothing marked done<\/i>/);
  assert.match(text, /<b>Tomorrow<\/b>/);
});

test('when MaishaOS is down the rest of the digest is still built', async () => {
  for (const hour of [7, 19]) {
    const text = await run({ hour, today: down, tomorrow: down });
    assert.match(text, /⚠️ <i>MaishaOS did not answer<\/i>/);
    assert.match(text, /Scores/);
    assert.match(text, /Headline/);
  }
});

test('in the evening one failed call only replaces its own part', async () => {
  const text = await run({ hour: 19, today: agenda({ done: [task('Send invoice')] }), tomorrow: down });
  assert.match(text, /Send invoice/);
  assert.match(text, /MaishaOS did not answer/);
});

test('titles and habit names are HTML-escaped', async () => {
  const today = agenda({
    due: [task('Fix <b>&</b> stuff')],
    habits: [{ name: 'Read <i>', state: 'open' }],
  });
  const text = await run({ hour: 7, today, tomorrow: agenda() });
  assert.match(text, /Fix &lt;b&gt;&amp;&lt;\/b&gt; stuff/);
  assert.match(text, /Read &lt;i&gt;/);
  assert.doesNotMatch(text, /Fix <b>/);
});

test('a list is capped at 8 items with a +N more line', async () => {
  const due = Array.from({ length: 11 }, (_, i) => task(`Task ${i + 1}`));
  const text = await run({ hour: 7, today: agenda({ due }), tomorrow: agenda() });
  assert.match(text, /Task 8\b/);
  assert.doesNotMatch(text, /Task 9\b/);
  assert.match(text, /• <i>\+3 more<\/i>/);
});

test('a missing done field is treated as an empty list', async () => {
  const today = agenda();
  delete today.done;
  delete today.counts.done;
  const text = await run({ hour: 19, today, tomorrow: agenda() });
  assert.match(text, /Nothing marked done/);
});
