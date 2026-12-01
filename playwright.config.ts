import fs from "node:fs";
import { defineConfig } from "@playwright/test";

const systemChrome = "/usr/bin/google-chrome";
const useSystemChrome = !process.env.CI && fs.existsSync(systemChrome);

export default defineConfig({
  testDir: "./tests/a11y",
  fullyParallel: true,
  workers: process.env.CI ? 2 : 4,
  timeout: 30_000,
  retries: 0,
  use: {
    baseURL: "http://127.0.0.1:4173",
    headless: true,
    launchOptions: useSystemChrome ? { executablePath: systemChrome } : {},
  },
  webServer: {
    command: "tsx tests/a11y/serve.ts",
    url: "http://127.0.0.1:4173",
    reuseExistingServer: !process.env.CI,
    timeout: 15_000,
  },
});
