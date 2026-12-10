import { test, expect } from '@playwright/test';

test.beforeEach(async ({ page }) => {
  await page.goto('./');
});

test('summary shows the counts from the Lean export', async ({ page }) => {
  await expect(page.locator('#stat-articles')).toHaveText('170');
  await expect(page.locator('#stat-footnotes')).toHaveText('133');
  await expect(page.locator('#stat-amendments')).toHaveText('17');
  await expect(page.locator('#stat-findings')).toHaveText('15');
  await expect(page.getByText('findings (4 errors)')).toBeVisible();
});

test('timeline lists all 17 amendments with court status', async ({ page }) => {
  await expect(page.locator('#timeline > li')).toHaveCount(17);
  await expect(page.locator('#timeline .court.struck-down')).toHaveCount(3);
  await expect(page.locator('#timeline .court.restored')).toContainText('20 Nov 2025');
});

test('severity filter narrows the findings table', async ({ page }) => {
  const rows = page.locator('#findings tr');
  await expect(rows).toHaveCount(15);
  await page.getByRole('button', { name: 'error (4)' }).click();
  await expect(rows).toHaveCount(4);
  await expect(page.getByRole('button', { name: 'error (4)' })).toHaveAttribute('aria-pressed', 'true');
  await page.getByRole('button', { name: 'all (15)' }).click();
  await expect(rows).toHaveCount(15);
});

test('picking a section shows its findings and amendment history', async ({ page }) => {
  await page.getByRole('button', { name: /^Article 96,/ }).click();
  const detail = page.locator('#detail');
  await expect(detail.getByRole('heading')).toHaveText(/^Article 96:/);
  await expect(detail).toContainText('Sixteenth Amendment');
  await expect(detail.locator('.sev.error')).toBeVisible();
  await expect(detail.getByRole('link', { name: 'Read it on bdlaws' })).toHaveAttribute('href', /section-\d+\.html$/);
});

test('search hides sections that do not match', async ({ page }) => {
  await page.getByLabel('Find a section by number or title').fill('judges');
  const visible = page.locator('#map button:visible');
  await expect(visible.first()).toBeVisible();
  expect(await visible.count()).toBeLessThan(170);
  await page.getByLabel('Find a section by number or title').fill('');
  await expect(visible).toHaveCount(170);
});

test('page has no console errors', async ({ page }) => {
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
  await page.reload();
  await expect(page.locator('#findings tr')).toHaveCount(15);
  await page.screenshot({ path: 'evidence/shots/site-full.png', fullPage: true });
  expect(errors).toEqual([]);
});
