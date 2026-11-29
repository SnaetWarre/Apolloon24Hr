// Isolated browser smoke check with WebGPU unavailable. Pass --cpu to disable WebGL2 too.
import { chromium } from 'playwright';
import { spawn } from 'node:child_process';
import { createServer } from 'node:net';
import { once } from 'node:events';
import { mkdir, writeFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
import path from 'node:path';
const cpuOnly = process.argv.includes('--cpu');
const renderer = cpuOnly ? 'CPU' : 'WebGL2';
const dir = path.resolve('.tmp-native-evidence', cpuOnly ? 'web-cpu' : 'webgl');
await mkdir(dir, { recursive: true });
const socket = createServer();
socket.listen(0, '127.0.0.1');
await once(socket, 'listening');
const port = socket.address().port;
await new Promise((r) => socket.close(r));
const child = spawn(path.resolve('native/target/debug/apolloon-native'), ['--server'], {
  env: { ...process.env, PORT: String(port), APOLLOON_NATIVE_DATA: path.join(dir, `check-${Date.now()}.db`) },
  stdio: ['ignore', 'pipe', 'pipe'],
});
let logs = '';
child.stdout.on('data', (b) => (logs += b));
child.stderr.on('data', (b) => (logs += b));
let browser;
try {
  const url = `http://127.0.0.1:${port}`;
  for (let i = 0; ; i++) {
    try {
      if ((await fetch(url + '/api/health')).ok) break;
    } catch {}
    if (i >= 100) throw new Error(logs);
    await new Promise((r) => setTimeout(r, 50));
  }
  const created = await fetch(url + '/api/action/runners.create', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ name: 'Browser runner', status: 'waiting' }),
  });
  assert(created.ok);
  const runner = await created.json();
  const peerRegistrations = {
    from: 'Second laptop',
    runners: [
      { id: 'peer-duplicate', name: 'browser runner', registration_source: 'manual', created_at: 1 },
      { id: 'peer-runner', name: 'Second laptop runner', registration_source: 'import', created_at: 1 },
    ],
    labels: [],
    labelImages: [],
    runnerLabels: [],
  };
  const merge = () =>
    fetch(url + '/api/action/runners.merge', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(peerRegistrations),
    });
  const merged = await merge();
  assert(merged.ok);
  assert.deepEqual(await merged.json(), { added: 1, same: 1, labels: 0 });
  const backup = await fetch(url + '/api/action/backups.create', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: '{}',
  });
  assert(backup.ok, await backup.text());
  const home = await fetch(url);
  assert(home.ok, 'WASM index must be served');
  assert((await home.text()).includes('app.js'));
  browser = await chromium.launch({ headless: true, args: ['--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 1366, height: 768 }, colorScheme: 'dark' });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => {
    if (m.type() === 'error') errors.push(m.text());
  });
  await page.addInitScript((cpuOnly) => {
    Object.defineProperty(navigator, 'gpu', { get: () => undefined, configurable: true });
    if (!cpuOnly) {
      // Rune keeps CPU-first pages off software GPUs, so present SwiftShader as hardware to keep the
      // WebGL2 handover covered on a GPU-less host.
      const getParameter = WebGL2RenderingContext.prototype.getParameter;
      WebGL2RenderingContext.prototype.getParameter = function (name) {
        if (name === 0x9245 || name === 0x1f00) return 'Apolloon check';
        if (name === 0x9246 || name === 0x1f01) return 'ANGLE (Apolloon check GPU)';
        return getParameter.call(this, name);
      };
    }
    if (cpuOnly) {
      const getContext = HTMLCanvasElement.prototype.getContext;
      HTMLCanvasElement.prototype.getContext = function (kind, ...options) {
        if (kind === 'webgl2' || kind === 'webgl' || kind === 'experimental-webgl') return null;
        return getContext.call(this, kind, ...options);
      };
    }
    const localNow = Date.now.bind(Date);
    Date.now = () => localNow() + 45_000;
  }, cpuOnly);
  const stateRequest = page.waitForResponse((r) => new URL(r.url()).pathname === '/api/state' && r.ok(), {
    timeout: 90000,
  });
  await page.goto(url);
  await stateRequest;
  await page.waitForFunction(() => document.querySelector('canvas') && !document.querySelector('#status'), null, {
    timeout: 90000,
  });
  await page.waitForResponse((r) => new URL(r.url()).pathname === '/api/state' && r.ok());
  const mark = cpuOnly ? 'web.gpu.failed' : 'web.handover.done';
  await page.waitForFunction((mark) => performance.getEntriesByName(mark).length > 0, mark, { timeout: 30000 });
  const canvases = await page.evaluate(() => document.querySelectorAll('canvas').length);
  assert(cpuOnly ? canvases >= 1 : canvases === 1, `${renderer} leaves a visible canvas`);
  console.log(`Rune draws with ${renderer} (${mark})`);
  const frame = await page.screenshot();
  const color = await page.evaluate(async (base64) => {
    const image = new Image();
    image.src = 'data:image/png;base64,' + base64;
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = image.width;
    canvas.height = image.height;
    const context = canvas.getContext('2d');
    context.drawImage(image, 0, 0);
    return Array.from(context.getImageData(1330, 710, 1, 1).data);
  }, frame.toString('base64'));
  assert.deepEqual(color, [24, 24, 26, 255], `${renderer} keeps the dark page panel`);
  const clickCanvasButton = async (button) => {
    await button.waitFor({ state: 'visible' });
    const bounds = await button.boundingBox();
    assert(bounds, 'Canvas button has visible bounds');
    await page.mouse.click(bounds.x + bounds.width / 2, bounds.y + bounds.height / 2);
  };
  await clickCanvasButton(page.getByRole('button', { name: 'Timing', exact: true }));
  const startButton = page.getByRole('button', { name: /^Start .+ Spatie \/ Enter$/ });
  await startButton.waitFor({ state: 'visible' });
  await page.screenshot({ path: path.join(dir, 'timing-before.png') });
  const press = page.waitForResponse((r) => r.url().endsWith('/api/action/race.handoff'), { timeout: 10000 });
  await clickCanvasButton(startButton);
  const response = await press;
  assert(response.ok(), await response.text());
  const { pressedAt } = response.request().postDataJSON();
  // SwiftShader's software WebGL2 takes ~0.5 s a frame here, which blurs the clock sample by
  // a second or so; the 45 s skew is what this checks.
  assert(
    Math.abs(pressedAt - Date.now()) < 6000,
    'Timing uses the server clock even when the browser clock is 45 seconds fast'
  );

  const persisted = await (await fetch(url + '/api/state')).json();
  assert.equal(persisted.race.activeRunnerId, runner.id, 'Browser click must start the waiting runner');
  const blockedMerge = await merge();
  assert.equal(blockedMerge.status, 409, 'An active first lap blocks merging even with no recorded laps');
  await writeFile(path.join(dir, 'state-after.json'), JSON.stringify(persisted, null, 2));
  await page.screenshot({ path: path.join(dir, 'webgl.png') });
  const recoveryRequest = page.waitForResponse((r) => r.url().endsWith('/api/recovery') && r.ok());
  await page.goto(url + '/admin?section=system');
  await recoveryRequest;
  await page.waitForResponse((r) => new URL(r.url()).pathname === '/api/state' && r.ok());
  await page.screenshot({ path: path.join(dir, 'recovery-before.png') });
  await page.goto(url + '/admin?section=preparation');
  await page.waitForResponse((r) => r.url().endsWith('/api/recovery') && r.ok());
  await page.waitForResponse((r) => new URL(r.url()).pathname === '/api/state' && r.ok());
  await page.waitForFunction((mark) => performance.getEntriesByName(mark).length > 0, mark, { timeout: 30000 });
  await page.screenshot({ path: path.join(dir, 'import-before.png') });
  // The page fades in after navigation. Let the button finish entering before pressing it.
  await page.mouse.move(330, 741);
  await page.waitForTimeout(1200);
  const picker = page.waitForEvent('filechooser', { timeout: 15000 });
  await page.mouse.click(330, 741, { delay: 120 });
  const chooser = await picker.catch(async (e) => {
    await page.screenshot({ path: path.join(dir, 'import-click-failed.png') });
    throw e;
  });
  await chooser.setFiles({
    name: 'inschrijvingen.csv',
    mimeType: 'text/csv',
    buffer: Buffer.from('nummer,naam,labels\n77,Browser Imported,Dames\n78,'),
  });
  await page.waitForTimeout(250);
  await page.screenshot({ path: path.join(dir, 'import-picked.png') });
  const importing = page.waitForResponse((r) => r.url().endsWith('/api/action/runners.importCsv'));
  await page.mouse.click(1259, 741);
  const imported = await importing;
  assert(imported.ok(), await imported.text());
  assert.deepEqual(await imported.json(), {
    created: 1,
    updated: 0,
    skipped: 1,
    errors: ['Rij 3: lopersnummer en naam ontbreekt'],
  });
  await page.waitForResponse((r) => new URL(r.url()).pathname === '/api/state' && r.ok());
  const afterImport = await (await fetch(url + '/api/state')).json();
  assert(afterImport.runners.some((r) => r.name === 'Browser Imported' && r.runnerNumber === '77'));
  await page.screenshot({ path: path.join(dir, 'import-after.png') });
  const clipboardChecks = await page.evaluate(async () => {
    const source = await (await fetch('/app.js')).text();
    const module = source.match(/from '(\.\/snippets\/[^']+\/platform\.js)'/)[1];
    const { writeClipboard } = await import(module);
    const descriptor = Object.getOwnPropertyDescriptor(navigator, 'clipboard');
    const execCommand = document.execCommand;
    const field = document.createElement('input');
    document.body.appendChild(field);
    field.focus();
    const count = document.querySelectorAll('textarea').length;
    const checks = [];
    try {
      Object.defineProperty(navigator, 'clipboard', { configurable: true, value: undefined });
      for (const text of ['http://host.example:5173/display/inside', '']) {
        let copied;
        document.execCommand = (command) => {
          copied = command === 'copy' ? document.activeElement.value : undefined;
          return true;
        };
        const copying = writeClipboard(text, '', new Uint8Array());
        checks.push(copied === text);
        await copying;
        checks.push(document.activeElement === field && document.querySelectorAll('textarea').length === count);
      }
      document.execCommand = () => false;
      checks.push(
        await writeClipboard('refused', '', new Uint8Array()).then(
          () => false,
          () => true
        )
      );
      checks.push(document.activeElement === field && document.querySelectorAll('textarea').length === count);
      let secureText;
      Object.defineProperty(navigator, 'clipboard', {
        configurable: true,
        value: { writeText: (text) => (secureText = text) },
      });
      await writeClipboard('secure context', '', new Uint8Array());
      checks.push(secureText === 'secure context');
      return checks;
    } finally {
      document.execCommand = execCommand;
      if (descriptor) Object.defineProperty(navigator, 'clipboard', descriptor);
      else delete navigator.clipboard;
      field.remove();
    }
  });
  assert(
    clipboardChecks.every(Boolean),
    'clipboard fallback is synchronous, handles empty text and failure, restores focus, and keeps the secure writer'
  );
  console.log('PASS: clipboard fallback, cleanup and secure-context writer');
  await writeFile(path.join(dir, 'browser-errors.json'), JSON.stringify(errors, null, 2));
  assert.equal(errors.length, 0, errors.join('\n'));
  console.log(
    `PASS: ${renderer} timing and CSV import, plus pre-race merge and first-lap protection over Rust HTTP/SQLite`
  );
} finally {
  if (browser) await browser.close();
  child.kill('SIGTERM');
  if (child.exitCode === null) await once(child, 'exit');
  await writeFile(path.join(dir, 'server.log'), logs);
}
