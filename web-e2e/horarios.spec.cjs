const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
test.beforeEach(async ({page}) => {
  await page.route('https://fonts.googleapis.com/**', r => r.abort());
  await page.goto('/');
  await expect(page.locator('.subject-card').first()).toBeVisible();
});
test('navegación y modo público sin API compartida', async ({page}, info) => {
  await expect(page.locator('#btn-open-sync')).toHaveCount(0);
  if (info.project.name === 'iphone-webkit') {
    await expect(page.locator('#tab-btn-alumno .tab-label-ios')).toBeVisible();
    await expect(page.locator('#tab-btn-alumno .tab-label-full')).toBeHidden();
  }
  await page.locator('#tab-btn-cursado').click();
  await expect(page.locator('#search-cursado')).toBeVisible();
  await page.locator('#tab-btn-correlativas').click();
  await expect(page.locator('#select-materia-correlativas')).toBeVisible();
  await page.locator('#tab-btn-alumno').click();
  await expect(page.locator('#search-alumno')).toBeVisible();
  expect((await page.request.get('/api/sync')).status()).toBe(404);
});
test('estado y tema persisten tras recargar', async ({page}) => {
  await page.locator('#search-alumno').fill('Geometr');
  const status = page.locator('.status-btn[data-id="2"][data-state="aprobado"]');
  await status.click();
  await expect(status).toHaveClass(/active/);
  await expect(page.locator('#stat-aprobadas')).toHaveText('1');
  await page.locator('#theme-select').selectOption('oscuro');
  await page.reload();
  await expect(status).toHaveClass(/active/);
  await expect(page.locator('#stat-aprobadas')).toHaveText('1');
  await expect(page.locator('html')).toHaveAttribute('data-theme','oscuro');
});
test('comisión y descarga PNG válida', async ({page}) => {
  await page.locator('#tab-btn-cursado').click();
  await page.locator('#search-cursado').fill('Geometr');
  await page.locator('.picker-radio-btn[data-toggle-materia="2"]').click();
  const chip = page.locator('.comision-chip[data-materia-id="2"]').first();
  await chip.click();
  await expect(page.locator('#stat-cursando')).toHaveText('1');
  const download = page.waitForEvent('download');
  await page.locator('#btn-export-schedule').click();
  const file = await download;
  expect(file.suggestedFilename()).toMatch(/\.png$/i);
  const bytes = fs.readFileSync(await file.path());
  expect(bytes.subarray(0,8).toString('hex')).toBe('89504e470d0a1a0a');
  expect(bytes.length).toBeGreaterThan(100);
});
test('dos usuarios no comparten estados del navegador', async ({page, browser}) => {
  await page.locator('#search-alumno').fill('Geometr');
  await page.locator('.status-btn[data-id="2"][data-state="aprobado"]').click();
  await expect(page.locator('#stat-aprobadas')).toHaveText('1');
  const other = await browser.newContext();
  try {
    const second = await other.newPage();
    await second.route('https://fonts.googleapis.com/**', r => r.abort());
    await second.goto(new URL('/', page.url()).href);
    await expect(second.locator('.subject-card').first()).toBeVisible();
    await expect(second.locator('#stat-aprobadas')).toHaveText('0');
  } finally { await other.close(); }
});
