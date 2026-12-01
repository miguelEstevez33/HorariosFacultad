const { defineConfig, devices } = require('@playwright/test');
module.exports = defineConfig({
  testDir: './web-e2e',
  testMatch: '**/*.spec.cjs',
  timeout: 45000,
  use: { baseURL: 'http://127.0.0.1:4173', trace: 'retain-on-failure', screenshot: 'only-on-failure', acceptDownloads: true },
  projects: [
    { name: 'iphone-webkit', use: { ...devices['iPhone 13'], browserName: 'webkit' } },
    { name: 'desktop-chromium', use: { ...devices['Desktop Chrome'] } }
  ],
  webServer: { command: 'node scripts/serve-web.cjs', url: 'http://127.0.0.1:4173', reuseExistingServer: false },
  reporter: [['list'], ['html', { open: 'never', outputFolder: 'dist/web-report' }]],
  outputDir: 'dist/web-test-results'
});
