// Captures 1080x1920 PNGs for each runner's /wrapped/card page via Playwright.
// Invoked by `apolloon-native wrapped cards` with a JSON job on stdin; writes JSON results to stdout.
import path from 'node:path';
import { chromium } from 'playwright';

let raw = '';
for await (const chunk of process.stdin) raw += chunk;
const job = JSON.parse(raw);

const browser = await chromium.launch({
  headless: true,
  executablePath: process.env.CHROMIUM_EXECUTABLE || undefined,
});
const made = {};
const failed = [];
try {
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
  for (const [index, runner] of job.runners.entries()) {
    const files = [];
    process.stderr.write(`\r${index + 1}/${job.runners.length} ${runner.name}`.padEnd(60));
    try {
      await page.goto(`${job.url}/wrapped/card?runner=${encodeURIComponent(runner.runnerId)}`);
      await page.waitForSelector('html[data-wrapped-ready="card"]', { timeout: 20_000 });
      const pages = page.locator('.wrapped-story');
      const count = await pages.count();
      for (let i = 0; i < count; i += 1) {
        const file = `${runner.fileName} ${i + 1}.png`;
        files.push(file);
        await pages.nth(i).screenshot({ path: path.join(job.outDir, file) });
      }
      made[runner.runnerId] = files;
    } catch (error) {
      failed.push(`${runner.name}: ${error instanceof Error ? error.message.split('\n')[0] : String(error)}`);
    }
  }
} finally {
  await browser.close();
}
process.stdout.write(JSON.stringify({ made, failed }));
