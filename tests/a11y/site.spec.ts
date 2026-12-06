import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import { PDFDocument } from "pdf-lib";

interface IndexManifest {
  build_id?: string;
  assets: {
    css: string;
    theme_init_js: string;
    js: string;
    favicon: string;
    favicon_ico?: string;
  };
  workflows: Array<{
    workflow_id: string;
    safety_sensitive: boolean;
    url: string;
  }>;
  routes: string[];
}

const manifestPath = path.resolve(process.cwd(), "dist/v1/index.json");
const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8")) as IndexManifest;

const ALL_ROUTES = [...manifest.routes, "/404.html"];
const SAFETY_ROUTES = new Set(
  manifest.workflows.filter((w) => w.safety_sensitive).map((w) => w.url)
);

test.describe("WCAG 2.2 AA + AAA Contrast, Reflow, Targets, Headers, Privacy & No-JS Gates", () => {
  for (const route of ALL_ROUTES) {
    test(`axe-core WCAG 2.2 AA + AAA 7:1 contrast, targets & privacy: ${route}`, async ({
      page,
      context,
    }) => {
      const thirdPartyRequests: string[] = [];
      page.on("request", (req) => {
        const url = req.url();
        if (
          !url.startsWith("http://127.0.0.1:4173") &&
          !url.startsWith("data:") &&
          !url.startsWith("blob:")
        ) {
          thirdPartyRequests.push(url);
        }
      });

      await page.goto(route, { waitUntil: "networkidle" });

      // Zero cookies, zero storage writes, zero third-party network requests
      expect(thirdPartyRequests).toEqual([]);
      expect(await context.cookies()).toEqual([]);
      const storageCount = await page.evaluate(
        () => window.localStorage.length + window.sessionStorage.length
      );
      expect(storageCount).toBe(0);

      // Contextual Quick Exit scoping check (both skip link + sticky button on safety_sensitive; zero elsewhere)
      const exitCount = await page.locator('[data-cd-exit="true"]').count();
      expect(exitCount).toBe(SAFETY_ROUTES.has(route) ? 2 : 0);

      // Axe WCAG 2.2 AA + AAA enhanced contrast (>= 7:1)
      const axeResults = await new AxeBuilder({ page })
        .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"])
        .withRules(["color-contrast-enhanced"])
        .analyze();
      expect(
        axeResults.violations,
        JSON.stringify(axeResults.violations, null, 2)
      ).toEqual([]);

      // Touch target floor: >= 44x44px for primary controls
      const undersized = await page.evaluate(() => {
        const els = Array.from(
          document.querySelectorAll(
            "a.cd-tile, a.cd-scenario-change, a.cd-scenario-chip, label.cd-pill, a.cd-official-link, a.cd-unlock-chip, a.cd-exit-btn, a.cd-back-link, a.cd-seg-btn, a.cd-support-link, button.cd-btn, button.cd-seg-btn, summary, .cd-nav a"
          )
        );
        const bad: string[] = [];
        for (const el of els) {
          const rect = el.getBoundingClientRect();
          if (rect.width === 0 && rect.height === 0) continue;
          if (rect.height < 43.5 || rect.width < 43.5) {
            bad.push(
              `${el.tagName}.${el.className} (${Math.round(rect.width)}x${Math.round(rect.height)}): "${el.textContent?.trim().slice(0, 30)}"`
            );
          }
        }
        return bad;
      });
      expect(undersized).toEqual([]);
    });

    test(`320px/400% zoom reflow & WCAG 1.4.12 text spacing: ${route}`, async ({
      page,
    }) => {
      await page.setViewportSize({ width: 320, height: 568 });
      await page.goto(route, { waitUntil: "networkidle" });

      const overflow320 = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth
      );
      expect(overflow320).toBeLessThanOrEqual(0);

      // Inject WCAG 1.4.12 text spacing overrides via CSSOM (respecting strict style-src 'self' CSP)
      await page.evaluate(() => {
        const sheet = document.styleSheets[0];
        sheet.insertRule(
          "* { line-height: 1.5 !important; letter-spacing: 0.12em !important; word-spacing: 0.16em !important; }",
          sheet.cssRules.length
        );
        sheet.insertRule(
          "p { margin-bottom: 2em !important; }",
          sheet.cssRules.length
        );
      });
      const overflowSpacing = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth
      );
      expect(overflowSpacing).toBeLessThanOrEqual(0);
    });
  }

  test("build stamp is labeled with the Pacific civil zone, never UTC (audit P1a)", async ({
    page,
  }) => {
    await page.goto("/");
    const body = (await page.locator("body").innerText()).replace(/\s+/g, " ");
    expect(body).toMatch(/\b(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) \d{1,2}, \d{4} PT\b/);
    expect(body).not.toMatch(/\d{4} UTC \u00B7/);
  });

  test("enforces _headers security/cache policies and _redirects 301 routes", async ({
    request,
  }) => {
    const homeRes = await request.get("/");
    expect(homeRes.status()).toBe(200);
    const homeHeaders = homeRes.headers();
    expect(homeHeaders["strict-transport-security"]).toContain("max-age=31536000");
    expect(homeHeaders["referrer-policy"]).toBe("no-referrer");
    expect(homeHeaders["cross-origin-opener-policy"]).toBe("same-origin");
    expect(homeHeaders["cross-origin-resource-policy"]).toBe("same-origin");
    expect(homeHeaders["content-security-policy"]).toContain("object-src 'none'");
    expect(homeHeaders["content-security-policy"]).toContain("frame-ancestors 'none'");
    expect(homeHeaders["cache-control"]).toBeUndefined();

    for (const safetyUrl of SAFETY_ROUTES) {
      const sRes = await request.get(safetyUrl);
      expect(sRes.status()).toBe(200);
      expect(sRes.headers()["cache-control"]).toBe("no-store");

      const bareUrl = safetyUrl.replace(/\/+$/, "");
      const bareRes = await request.get(bareUrl, { maxRedirects: 0 });
      expect(bareRes.headers()["cache-control"]).toBe("no-store");
    }

    const cssRes = await request.get(manifest.assets.css);
    expect(cssRes.status()).toBe(200);
    expect(cssRes.headers()["cache-control"]).toBe(
      "public, max-age=31536000, immutable"
    );

    const themeInitRes = await request.get(manifest.assets.theme_init_js);
    expect(themeInitRes.status()).toBe(200);
    expect(themeInitRes.headers()["cache-control"]).toBe(
      "public, max-age=31536000, immutable"
    );

    const favSvg = await request.get("/favicon.svg");
    expect(favSvg.status()).toBe(200);
    const favIco = await request.get("/favicon.ico");
    expect(favIco.status()).toBe(200);
    expect(favIco.headers()["content-type"]).toContain("image/x-icon");

    const orIndex = await request.get("/or/", { maxRedirects: 0 });
    expect(orIndex.status()).toBe(200);

    const legacyBridges = await request.get("/bridges/", { maxRedirects: 0 });
    expect(legacyBridges.status()).toBe(301);
    expect(legacyBridges.headers()["location"]).toContain("/or/bridges/");

    const splatBridge = await request.get("/bridges/snap/", { maxRedirects: 0 });
    expect(splatBridge.status()).toBe(301);
    expect(splatBridge.headers()["location"]).toBe("/or/bridges/snap/");

    const legacyHelpers = await request.get("/helpers/", { maxRedirects: 0 });
    expect(legacyHelpers.status()).toBe(301);
    expect(legacyHelpers.headers()["location"]).toContain("/or/helpers/");

    const legacySafety = await request.get("/or/safety-lease/", {
      maxRedirects: 0,
    });
    expect(legacySafety.status()).toBe(301);
    expect(legacySafety.headers()["location"]).toBe("/or/safety-options/");

    const legacyLeaseOptions = await request.get("/or/lease-options/", {
      maxRedirects: 0,
    });
    expect(legacyLeaseOptions.status()).toBe(301);
    expect(legacyLeaseOptions.headers()["location"]).toBe("/or/safety-options/");

    const retiredSubsidized = await request.get("/or/renters/subsidized_aid/", {
      maxRedirects: 0,
    });
    expect(retiredSubsidized.status()).toBe(301);
    expect(retiredSubsidized.headers()["location"]).toBe(
      "/or/bridges/#fed-hud-hotma-safe-harbor"
    );

    const retiredHeat = await request.get("/or/renters/rent_heat_aid/", {
      maxRedirects: 0,
    });
    expect(retiredHeat.status()).toBe(301);
    expect(retiredHeat.headers()["location"]).toBe(
      "/or/bridges/#fed-renter-weatherization"
    );

    const legacyRenewal = await request.get("/or/benefits/renewal/no/", {
      maxRedirects: 0,
    });
    expect(legacyRenewal.status()).toBe(301);
    expect(legacyRenewal.headers()["location"]).toBe(
      "/or/benefits/renewal/exempt_or_other/"
    );

    const llmsResp = await request.get("/llms.txt");
    expect(llmsResp.status()).toBe(200);
    expect(llmsResp.headers()["content-type"]).toContain("charset=utf-8");

    const robotsResp = await request.get("/robots.txt");
    expect(robotsResp.status()).toBe(200);
    expect(robotsResp.headers()["content-type"]).toContain("charset=utf-8");

    const v1Bare = await request.get("/v1", { maxRedirects: 0 });
    expect(v1Bare.status()).toBe(301);
    expect(v1Bare.headers()["location"]).toBe("/v1/index.json");

    const v1Slash = await request.get("/v1/", { maxRedirects: 0 });
    expect(v1Slash.status()).toBe(301);
    expect(v1Slash.headers()["location"]).toBe("/v1/index.json");
  });

  test("forced-colors & reduced-motion preserve distinct solid/dashed/double/dotted authority borders", async ({
    page,
  }) => {
    await page.emulateMedia({
      forcedColors: "active",
      reducedMotion: "reduce",
    });

    await page.goto("/or/renters/eviction_notice/nonpayment/yes/", {
      waitUntil: "networkidle",
    });
    const borderWidth = await page
        .locator(".cd-pass")
        .evaluate((el) => parseFloat(getComputedStyle(el).borderTopWidth));
    expect(borderWidth).toBeGreaterThanOrEqual(2);

    const ruleStyle = await page
      .locator(".cd-auth-rule_bound")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);
    const judgeStyle = await page
      .locator(".cd-auth-judgment_bound")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);

    expect(ruleStyle).toBe("solid");
    expect(judgeStyle).toBe("dashed");

    await page.goto("/or/family/start_case/yes/", {
      waitUntil: "networkidle",
    });
    const localStyle = await page
      .locator(".cd-auth-local_varies")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);
    expect(localStyle).toBe("dotted");

    await page.goto("/or/benefits/renewal/expansion_19_64/", {
      waitUntil: "networkidle",
    });
    const courtStyle = await page
      .locator(".cd-auth-in_court")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);
    expect(courtStyle).toBe("double");
  });

  test("complete Housing Court, Family Court, and static bridge filter flows with JavaScript disabled", async ({
    browser,
  }) => {
    const context = await browser.newContext({ javaScriptEnabled: false });
    const page = await context.newPage();

    // 1. State Front Door -> Oregon Hub -> Housing Court triage flow with benefit letter
    await page.goto("/");
    await expect(page.locator("h1")).toHaveText("Pick your state.");
    await page.getByRole("link", { name: /^Oregon/i }).click();
    await expect(page).toHaveURL(/\/or\/$/);
    await expect(page.locator(".cd-tile-wide")).toHaveCount(0);
    await page.getByRole("link", { name: /Housing Court/i }).click();
    await expect(page).toHaveURL(/\/or\/renters\/$/);

    await page.getByRole("link", { name: /Eviction notice/i }).click();
    await expect(page).toHaveURL(/\/or\/renters\/eviction_notice\/$/);
    await page.getByRole("link", { name: /Unpaid rent notice/i }).click();
    await expect(page.locator(".cd-scope-note")).toContainText(
      /waive court fees/i
    );
    await page.getByRole("link", { name: /Have benefit letter/i }).click();

    await expect(page).toHaveURL(/\/or\/renters\/eviction_notice\/nonpayment\/yes\/$/);
    await expect(page.locator(".cd-scenario-line")).toContainText(
      /Eviction notice/i
    );
    await expect(
      page.locator(".cd-scenario-line .cd-scenario-change")
    ).toHaveText(/Change/i);
    await expect(
      page.locator('.cd-sequence-note a[href="/or/renters/eviction_court/"]')
    ).toHaveText("Court summons");
    await expect(page.getByText(/Set by law/i).first()).toBeVisible();
    await expect(page.getByText(/Case-by-case/i).first()).toBeVisible();
    await expect(page.locator(".cd-auth-sub").first()).toBeVisible();
    await expect(
      page.getByText(/save letter for fee waiver if sued/i)
    ).toBeVisible();
    // Single-bridge yes-pass folds .cd-unlock-box into the step + proof drawer
    await expect(page.locator(".cd-unlock-box")).toHaveCount(0);

    // Expand native <details> legal proof drawer with zero JS
    await page.getByText(/Law, dates & official links/i).click();
    await expect(
      page.locator("strong", { hasText: /ORS 90\.394/i })
    ).toBeVisible();
    await expect(
      page.locator('a[href="/or/bridges/#or-court-fee-waiver"]')
    ).toBeVisible();

    // Negative unlock check: no-letter route must not show active unlock chip
    await page.goto("/or/renters/eviction_notice/nonpayment/no/");
    await expect(page.locator(".cd-unlock-chip")).toHaveCount(0);

    // Multi-bridge yes-pass (/or/benefits/unlock/yes/) retains .cd-unlock-box with all 6 links (incl. Medicare Extra Help + weatherization)
    await page.goto("/or/benefits/unlock/yes/");
    await expect(page.locator(".cd-unlock-box .cd-section-label")).toHaveText(
      "With your benefit letter, you can also:"
    );
    await expect(page.locator(".cd-unlock-chip")).toHaveCount(6);

    // 2. Family Court triage flow (linked Lease & Safety + 30-day response + folded fee waiver) with zero JS
    await page.goto("/or/");
    await page.getByRole("link", { name: /Family Court/i }).click();
    await expect(page).toHaveURL(/\/or\/family\/$/);
    await expect(
      page.locator('.cd-scope-note a[href="/or/safety-options/"]')
    ).toHaveText("Lease & Safety");
    await page.getByRole("link", { name: /Served court papers/i }).click();
    await page.getByRole("link", { name: /Have benefit letter/i }).click();
    await expect(page).toHaveURL(/\/or\/family\/served_papers\/yes\/$/);
    await expect(page.locator(".cd-steps")).toContainText(/30 days/i);
    await expect(page.locator(".cd-steps")).toContainText(
      /Submit waiver form with Response/i
    );
    await expect(page.locator(".cd-unlock-box")).toHaveCount(0);

    // 3. Pre-rendered static /or/bridges/<proof>/ routes work 100% without JS
    await page.goto("/or/bridges/");
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText(
      "Reuse one benefit letter"
    );
    await expect(page.locator("#cd-bridge-status")).toContainText(
      "Showing all 10 legal bridges."
    );

    await page.getByRole("link", { name: /LIHEAP \(heat\)/i }).click();
    await expect(page).toHaveURL(/\/or\/bridges\/liheap\/$/);
    await expect(page.locator("#cd-bridge-status")).toContainText(
      "LIHEAP (heat) unlocks 1 of 10 legal bridges."
    );
    await expect(page.locator("#fed-renter-weatherization")).toBeVisible();
    await expect(page.locator("#fed-wic-adjunct")).toHaveCount(0);

    await page.getByRole("link", { name: /Clear selection/i }).click();
    await expect(page).toHaveURL(/\/or\/bridges\/$/);
    await expect(page.locator("#cd-bridge-status")).toContainText(
      "Showing all 10 legal bridges."
    );

    await page.getByRole("link", { name: /Protective order \(FAPA\)/i }).click();
    await expect(page).toHaveURL(/\/or\/bridges\/protective_order\/$/);
    await expect(page.locator("#or-fapa-housing-support-shield")).toBeVisible();

    await page.getByRole("link", { name: /Medicare Savings \(MSP\)/i }).click();
    await expect(page).toHaveURL(/\/or\/bridges\/msp\/$/);
    await expect(page.locator("#fed-msp-part-d-lis")).toBeVisible();

    await context.close();
  });

  test("keyboard-only navigation works with zero focus occlusion including sticky Quick Exit pages", async ({
    page,
  }) => {
    for (const url of ["/or/benefits/", "/or/family/", "/or/safety-options/"]) {
      await page.goto(url, { waitUntil: "networkidle" });
      for (let i = 0; i < 8; i++) {
        await page.keyboard.press("Tab");
        const occluded = await page.evaluate(() => {
          const el = document.activeElement;
          if (!el) return true;
          const r = el.getBoundingClientRect();
          if (r.top < 0 || r.bottom > window.innerHeight) return true;
          const exitBar = document.querySelector(".cd-exit-bar");
          if (exitBar && !exitBar.contains(el) && !el.classList.contains("cd-skip")) {
            const barRect = exitBar.getBoundingClientRect();
            const overlapsVertically = r.top < barRect.bottom && r.bottom > barRect.top;
            const overlapsHorizontally = r.left < barRect.right && r.right > barRect.left;
            if (overlapsVertically && overlapsHorizontally) return true;
          }
          return false;
        });
        expect(occluded).toBe(false);
      }
    }
  });

  test("Quick Exit sticky bar, skip link, non-repeat Shift guard, and DOM wipe work offline", async ({
    page,
  }) => {
    await page.route("https://www.weather.gov/**", async (route) => {
      await route.fulfill({
        status: 200,
        contentType: "text/html",
        body: "<!DOCTYPE html><html lang='en'><head><title>Weather</title></head><body>Weather stub</body></html>",
      });
    });

    await page.goto("/or/safety-options/", { waitUntil: "networkidle" });

    const stickyPos = await page
      .locator(".cd-exit-bar")
      .evaluate((el) => getComputedStyle(el).position);
    expect(stickyPos).toBe("sticky");

    // Holding Shift (repeat: true) or pressing another key resets the counter
    await page.evaluate(() => {
      for (let i = 0; i < 5; i++) {
        window.dispatchEvent(
          new KeyboardEvent("keydown", { key: "Shift", repeat: true })
        );
      }
    });
    expect(page.url()).toContain("/or/safety-options/");

    await page.keyboard.press("Shift");
    await page.keyboard.press("Shift");
    await page.keyboard.press("a");
    await page.keyboard.press("Shift");
    expect(page.url()).toContain("/or/safety-options/");

    // Stub clipboard.writeText before triple-Shift to verify clipboard wipe
    await page.evaluate(() => {
      (window as unknown as { __cdClipboardCleared?: boolean }).__cdClipboardCleared = false;
      Object.defineProperty(navigator, "clipboard", {
        configurable: true,
        value: {
          writeText: async (text: string) => {
            if (text === "") {
              (window as unknown as { __cdClipboardCleared?: boolean }).__cdClipboardCleared = true;
            }
          },
        },
      });
    });

    // Three distinct Shift taps immediately replace the page
    await page.keyboard.press("Shift");
    await page.keyboard.press("Shift");
    await page.waitForURL("https://www.weather.gov/**");
    await expect(page).toHaveTitle("Weather");
  });

  test("about stacked cards have vertical gaps and active nav state", async ({
    page,
  }) => {
    await page.goto("/about/", { waitUntil: "networkidle" });
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText("About");
    const gaps = await page.evaluate(() => {
      const cards = Array.from(document.querySelectorAll(".cd-card"));
      const out: number[] = [];
      for (let i = 1; i < cards.length; i++) {
        out.push(
          cards[i].getBoundingClientRect().top -
            cards[i - 1].getBoundingClientRect().bottom
        );
      }
      return out;
    });
    expect(gaps.length).toBeGreaterThanOrEqual(2);
    for (const g of gaps) expect(g).toBeGreaterThanOrEqual(14);
  });

  test("hardened .ics calculator handles 10/13d + mailed (+3d), bounds check, RFC 5545 folding, and print media", async ({
    page,
  }) => {
    await page.goto("/or/renters/eviction_notice/nonpayment/yes/", {
      waitUntil: "networkidle",
    });

    const preview = page.locator("[data-cd-deadline-preview]").first();
    const deadlineCell = page.locator("[data-cd-deadline-cell]").first();
    const input = page.locator("[data-cd-date-input]").first();
    const icsBtn = page.locator("[data-cd-ics-btn]").first();

    // Desktop control bar keeps all controls including Save .ics on a single row
    const controlRowSpread = await page.evaluate(() => {
      const row = document.querySelector(".cd-clock-box .cd-tools-row");
      if (!row) return 999;
      const tops = Array.from(row.children).map((el) =>
        Math.round(el.getBoundingClientRect().top)
      );
      return Math.max(...tops) - Math.min(...tops);
    });
    expect(controlRowSpread).toBeLessThan(8);
    await expect(page.locator(".cd-clock-hint").first()).toContainText(
      /2-day-early calendar reminder/i
    );
    await expect(deadlineCell).toHaveText("Earliest: 10 days");

    // Blank date warns instead of silently downloading
    await icsBtn.click();
    await expect(preview).toContainText(/Enter the start date first/i);

    // Out-of-bounds year warns
    await input.fill("1999-01-01");
    await expect(preview).toContainText(/Check the year/i);
    await expect(deadlineCell).toHaveText("Earliest: 10 days");

    // Default 10-day calculation (Dec 1 + 10 days = Fri, Dec 11, 2026)
    await input.fill("2026-12-01");
    await expect(preview).toContainText("Fri, Dec 11, 2026 (+10 days");
    await expect(deadlineCell).toHaveText("Fri, Dec 11, 2026");

    // Switch to 13-day (day 5-7) and check Mailed (+3d) => +16 days = Thu, Dec 17, 2026
    await page.locator('[data-cd-days-radio][value="13"]').first().check();
    await page.locator("[data-cd-mail-extra-for]").first().check();
    await expect(preview).toContainText("Thu, Dec 17, 2026 (+16 days");
    await expect(deadlineCell).toHaveText("Thu, Dec 17, 2026");

    // Download .ics and inspect RFC 5545 output
    const downloadPromise = page.waitForEvent("download");
    await icsBtn.click();
    const download = await downloadPromise;
    expect(download.suggestedFilename()).toBe(
      "deadline-us-or-renters-core-20261217.ics"
    );
    const dlPath = await download.path();
    expect(dlPath).toBeTruthy();
    const icsRaw = fs.readFileSync(dlPath!, "utf8");
    expect(icsRaw).toContain("DTSTART;VALUE=DATE:20261217\r\n");
    expect(icsRaw).toContain("TRIGGER:-P2D\r\n");
    for (const line of icsRaw.split("\r\n")) {
      expect(Buffer.byteLength(line, "utf8")).toBeLessThanOrEqual(75);
    }

    // Print hardening: beforeprint opens both cover slip & law drawer; print CSS preserves URLs & deadline preview
    const coverDet = page.locator("[data-cd-cover-details]").first();
    const lawDet = page.locator("[data-cd-print-open]").last();
    expect(await coverDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);
    expect(await lawDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);

    await page.evaluate(() => window.dispatchEvent(new Event("beforeprint")));
    await page.emulateMedia({ media: "print" });

    expect(await coverDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(true);
    expect(await lawDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(true);
    await expect(page.locator(".cd-slip-blanks").first()).toContainText("Name:");
    await expect(preview).toBeVisible();
    await expect(page.locator(".cd-official-link").first()).toBeVisible();
    await expect(page.locator(".cd-header")).toBeHidden();
    await expect(page.locator(".cd-footer")).toBeHidden();

    await page.emulateMedia({ media: "screen" });
    await page.evaluate(() => window.dispatchEvent(new Event("afterprint")));
    expect(await coverDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);
    expect(await lawDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);
  });

  test("single-URL safety pages (/or/id-records/ and /or/safety-options/) use WAI-ARIA segmented controls in RAM without URL or history leakage", async ({
    page,
  }) => {
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    const idStartUrl = page.url();
    const idStartHistory = await page.evaluate(() => window.history.length);

    const primaryGroup = page
      .locator('.cd-seg-track[role="radiogroup"]')
      .first();
    const primaryRadios = primaryGroup.locator(
      'button.cd-seg-btn[role="radio"]'
    );
    await expect(primaryRadios).toHaveCount(4);
    await expect(primaryRadios.nth(0)).toHaveAttribute("aria-checked", "true");
    await expect(primaryRadios.nth(0)).toHaveText("Court name or sex change");
    await expect(primaryRadios.nth(1)).toHaveText("DMV sex marker only");
    await expect(primaryRadios.nth(2)).toHaveText("Oregon birth record");
    await expect(primaryRadios.nth(3)).toHaveText("Free ID (unhoused)");

    const letterControls = page.locator('[data-seg-controls="has_benefit_letter"]');
    const letterHiddenNote = page.locator('[data-seg-hidden-note="has_benefit_letter"]');
    await expect(letterControls).toBeVisible();
    await expect(letterControls).toContainText(/waive the \$124 court filing fee/i);
    await expect(letterHiddenNote).toBeHidden();
    await expect(
      page.getByText(/Also update: passport & birth record/i).first()
    ).toBeVisible();
    await expect(page.getByText(/\(SS-5\)/i).first()).toBeVisible();

    // Keyboard ArrowRight switches primary selection in RAM and replaces letter toggle with explanation note on DMV option
    await primaryRadios.nth(0).focus();
    await page.keyboard.press("ArrowRight");
    await expect(primaryRadios.nth(1)).toHaveAttribute("aria-checked", "true");
    await expect(letterControls).toBeHidden();
    await expect(letterHiddenNote).toBeVisible();
    await expect(letterHiddenNote).toContainText(
      /No court petition needed for DMV sex markers/i
    );
    expect(page.url()).toBe(idStartUrl);
    expect(await page.evaluate(() => window.history.length)).toBe(
      idStartHistory
    );
    await expect(
      page.locator('[data-cd-branch-item="2"] .cd-step-title').first()
    ).toBeVisible();
    await expect(page.locator('[data-cd-branch-item="2"]')).toContainText(
      "Also update: Oregon birth record"
    );
    await expect(page.locator('[data-cd-branch-item="2"]')).toContainText(
      "Rule in court"
    );

    // Switch back to Court name or sex change and select No benefit letter
    await primaryRadios.nth(0).click();
    await expect(letterControls).toBeVisible();
    await expect(letterHiddenNote).toBeHidden();
    const noLetterRadio = letterControls
      .locator('button.cd-seg-btn[role="radio"]')
      .filter({ hasText: "No benefit letter" });
    await noLetterRadio.click();
    await expect(noLetterRadio).toHaveAttribute("aria-checked", "true");
    expect(page.url()).toBe(idStartUrl);
    expect(await page.evaluate(() => window.history.length)).toBe(
      idStartHistory
    );

    // Safety Options: 24/7 confidential hotline, $0 2-year FAPA (branch 0), all 4 ORS 90.453 proofs (branch 1), and ORS 90.459 lock change (branch 2)
    await page.goto("/or/safety-options/", { waitUntil: "networkidle" });
    const safetyStartUrl = page.url();
    const safetyStartHistory = await page.evaluate(() => window.history.length);
    await expect(page.locator(".cd-support-link")).toContainText(
      "1\u2011800\u2011799\u20117233"
    );

    // Branch 0: Get restraining order (FAPA)
    await expect(
      page.locator('[data-cd-branch-item="0"] .cd-pass-head h2')
    ).toHaveText("Get restraining order");
    await expect(
      page.locator('[data-cd-branch-item="0"] .cd-unlock-chip')
    ).toContainText(/Lease exit, locks & privacy/i);

    // Branch 1: End lease early (all 4 ORS 90.453 proofs)
    const leaseRadio = page
      .locator('.cd-seg-btn[role="radio"]')
      .filter({ hasText: "End lease early" });
    await leaseRadio.click();
    await expect(leaseRadio).toHaveAttribute("aria-checked", "true");
    expect(page.url()).toBe(safetyStartUrl);
    expect(await page.evaluate(() => window.history.length)).toBe(
      safetyStartHistory
    );
    const group = page
      .locator('[data-cd-branch-item="1"] .cd-proof-choice-group')
      .first();
    await expect(group).toContainText("Protective order");
    await expect(group).toContainText("Police report");
    await expect(group).toContainText("Conviction record");
    await expect(group).toContainText("Free advocate statement");

    // Branch 2: Stay and change locks (ORS 90.459)
    const lockRadio = page
      .locator('.cd-seg-btn[role="radio"]')
      .filter({ hasText: "Stay and change locks" });
    await lockRadio.click();
    await expect(lockRadio).toHaveAttribute("aria-checked", "true");
    expect(page.url()).toBe(safetyStartUrl);
    expect(await page.evaluate(() => window.history.length)).toBe(
      safetyStartHistory
    );
    await expect(
      page.getByText(/Ask your landlord in writing for a prompt lock change/i)
    ).toBeVisible();
    await expect(
      page.locator('[data-cd-branch-item="2"] .cd-pass-head h2')
    ).toHaveText("Stay and change locks");
    const lockStepMeta = await page
      .locator('[data-cd-branch-item="2"] .cd-step-meta-line')
      .first()
      .innerText();
    expect(lockStepMeta.trim()).not.toMatch(/·$/);
    expect(lockStepMeta).not.toContain("Set by law");
    const lockTrack = page.locator('[data-cd-branch-item="2"] .cd-clock-track');
    await expect(lockTrack).toContainText("Request given");
    await expect(lockTrack).toContainText(
      "Promptly (the law sets no fixed day count)"
    );
    await expect(lockTrack).toContainText("You may change locks & give key");
    await expect(
      page.locator('[data-cd-branch-item="2"] .cd-pass-help')
    ).toContainText(/Legal aid: Oregon Law Help/i);
    await expect(
      page.locator('[data-cd-branch-item="2"] .cd-pass-help')
    ).toContainText(/Shelter, rent & local help: call 211/i);
    await expect(
      page.locator('[data-cd-branch-item="2"] [data-cd-date-input]')
    ).toHaveCount(0);
    await expect(
      page.locator('[data-cd-branch-item="2"] [data-cd-ics-btn]')
    ).toHaveCount(0);
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText(
      "Topics"
    );
  });

  test("UI & marketability audit fixes: build stamp, pass disclaimer, human fallback, steward email, single-paragraph cover slip + copy, unique date labels, schedule box, TOC, helpers & flyer QR", async ({
    page,
    request,
  }) => {
    const llmsRes = await request.get("/llms.txt");
    const llmsBody = await llmsRes.text();
    expect(llmsBody).toContain("Steward: The Editor (editor@civicdesk.net).");
    expect(llmsBody).toContain("Oregon Protection Orders & Lease Safety");
    expect(llmsBody).not.toContain("Lease Options");

    // Benefits renewal pass: build stamp, unique date label, recurring schedule box (no fake Deadline 2 input), single-paragraph cover slip + Copy button, pass disclaimer + 211 fallback, active nav
    await page.goto("/or/benefits/renewal/expansion_19_64/", {
      waitUntil: "networkidle",
    });
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText("Topics");
    await expect(page.locator(".cd-build-stamp")).toContainText(
      manifest.build_id ?? ""
    );
    await expect(page.locator(".cd-auth-mixed")).toHaveText("Mixed rule types");
    await expect(page.locator(".cd-auth-sub")).toHaveText(
      "Steps below: Challenged in court \u00B7 Set by law."
    );
    await expect(page.locator("[data-cd-date-input]")).toHaveCount(1);
    await expect(page.locator(".cd-date-label")).toHaveText("Notice date");
    // OHA hold-harmless (Nov. 23, 2026): no recurring 180-day schedule box until late 2027.
    await expect(page.locator(".cd-schedule-box")).toHaveCount(0);
    await expect(page.locator(".cd-pass").first()).toContainText(
      /6-month renewals for expansion adults start in late 2027/i
    );
    await expect(page.locator(".cd-pass-help")).toContainText("211");
    await expect(page.locator(".cd-pass-disclaimer")).toContainText(
      /Not government or legal advice/i
    );

    // Cover slip has a single clerk-facing request paragraph (not 3 duplicated asks) + working Copy cover slip button
    await page.getByText(/Printable legal cover slip/i).click();
    const slipParagraphs = page.locator(
      ".cd-cover-slip p:not(.cd-slip-heading):not(.cd-slip-blanks)"
    );
    // 1 request paragraph + 1 "Laws checked" attribution line = 2
    await expect(slipParagraphs).toHaveCount(2);
    await expect(page.locator('[data-cd-cover-details] [data-cd-print]')).toHaveText(
      "Print with cover slip"
    );
    await expect(page.locator("[data-cd-copy-slip]")).toHaveText("Copy cover slip");
    await page.locator("[data-cd-copy-slip]").click();
    await expect(page.locator("[data-cd-copy-status]")).toContainText(
      /Copied cover slip text|Select and copy/i
    );

    // Variable-depth wizards omit "Question 1 of 2" and keep OHP/benefit-letter/SNAP copy accurate
    await page.goto("/or/benefits/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-step-progress")).toHaveCount(0);
    await expect(page.getByText(/Got OHP renewal notice/i)).toBeVisible();
    await expect(
      page.getByText(/Skip WIC math, housing checks & court fees/i)
    ).toBeVisible();
    await expect(page.locator(".cd-scope-note")).toContainText(/Oregon ONE/i);

    await page.goto("/or/renters/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-step-progress")).toHaveCount(0);

    // Eviction court: defaults to 15 days (nonpayment), updates live on select, folds duplicate unlock box
    await page.goto("/or/renters/eviction_court/yes/", {
      waitUntil: "networkidle",
    });
    const fedDeadlineCell = page.locator("[data-cd-deadline-cell]");
    await expect(fedDeadlineCell).toHaveText("15 days (nonpayment)");
    await page.locator('[data-cd-days-radio][value="7"]').check();
    await expect(page.locator('[data-cd-days-radio][value="7"]')).toBeChecked();
    await expect(fedDeadlineCell).toHaveText("Other cause (7d)");
    await expect(page.locator(".cd-unlock-box")).toHaveCount(0);

    // Eviction sealing: $0 appears only once in visible pass text
    await page.goto("/or/renters/eviction_sealing/", {
      waitUntil: "networkidle",
    });
    const visibleSealingText = await page
      .locator(".cd-pass")
      .evaluate((el) => {
        const clone = el.cloneNode(true) as HTMLElement;
        clone.querySelectorAll("details").forEach((d) => d.remove());
        return clone.innerText;
      });
    expect(visibleSealingText.match(/\$0/g)?.length ?? 0).toBe(1);

    // Child support question asks specifically for OHP, TANF, or SSI; start_case has 63-day clock
    await page.goto("/or/family/child_support/", { waitUntil: "networkidle" });
    await expect(page.locator("h1")).toHaveText(
      "Do you have an OHP, TANF, or SSI letter?"
    );
    await page.goto("/or/family/start_case/yes/", { waitUntil: "networkidle" });
    await expect(page.locator("[data-cd-deadline-cell]")).toHaveText(
      "63 calendar days"
    );
    await expect(page.locator("[data-cd-ics-btn]")).toHaveCount(1);

    // About page deduplicates footer email & GitHub links; Bridges desktop grid wraps without orphan stretch
    await page.goto("/about/", { waitUntil: "networkidle" });
    await expect(page.locator('footer a[href^="mailto:"]')).toHaveCount(0);
    await page.setViewportSize({ width: 1280, height: 900 });
    await page.goto("/or/bridges/", { waitUntil: "networkidle" });
    const btnWidths = await page
      .locator(".cd-seg-track-wrap .cd-seg-btn")
      .evaluateAll((els) =>
        els.map((el) => Math.round(el.getBoundingClientRect().width))
      );
    expect(btnWidths.length).toBe(9);
    expect(Math.max(...btnWidths) - Math.min(...btnWidths)).toBeLessThanOrEqual(
      4
    );

    // Renewal expansion pass: single primary button + "Related legal bridge:" + background refs inside accordion
    await page.goto("/or/benefits/renewal/expansion_19_64/", {
      waitUntil: "networkidle",
    });
    const renewalActions = page.locator(".cd-official-link");
    await expect(renewalActions).toHaveCount(1);
    await expect(renewalActions.first()).toContainText(
      /Confirm address online/i
    );
    await expect(page.locator(".cd-unlock-box .cd-section-label")).toHaveText(
      "Related legal bridge:"
    );
    await page.getByText(/Law, dates & official links/i).click();
    const renewalLaw = page.locator(".cd-details-body").last();
    await expect(renewalLaw).toContainText(/Background note:/i);
    await expect(renewalLaw).toContainText(/Medicaid\.gov/i);
    await expect(renewalLaw).toContainText(/2027 exemption check/i);

    await page.goto("/or/benefits/renewal/exempt_or_other/", {
      waitUntil: "networkidle",
    });
    const exemptDeadlineCell = page.locator("[data-cd-deadline-cell]");
    await expect(exemptDeadlineCell).toHaveText("Reply due: 30+ days");
    await page.locator("[data-cd-date-input]").fill("2026-12-01");
    await expect(exemptDeadlineCell).toHaveText("Thu, Dec 31, 2026");
    await expect(page.locator("[data-cd-deadline-preview]")).toContainText(
      "Calculated deadline: Thu, Dec 31, 2026 (+30 days"
    );

    // Benefits denial pass: single Notice date input drives both 10-day and 90-day previews + Form MSC 0443
    await page.goto("/or/benefits/denial/", { waitUntil: "networkidle" });
    await expect(page.locator("[data-cd-date-input]")).toHaveCount(1);
    expect(await page.locator(".cd-date-label").allTextContents()).toEqual([
      "Notice date",
    ]);
    await expect(page.locator(".cd-steps")).toContainText(/Form MSC 0443/i);
    await expect(
      page.getByRole("button", { name: /Save 10-day \.ics/i })
    ).toBeVisible();
    await expect(
      page.getByRole("button", { name: /Save 90-day \.ics/i })
    ).toBeVisible();
    await expect(
      page.locator('[data-cd-deadline-cell][data-ics-days="10"]')
    ).toHaveText("Keep coverage: 10 days");
    await page.locator("[data-cd-use-today]").click();
    await expect(
      page.locator('[data-cd-deadline-preview][data-ics-days="10"]')
    ).toContainText(/\S+/);
    await expect(
      page.locator('[data-cd-deadline-preview][data-ics-days="90"]')
    ).toContainText(/\S+/);
    await expect(
      page.locator('[data-cd-deadline-cell][data-ics-days="10"]')
    ).toHaveText(/^[A-Z][a-z]{2}, [A-Z][a-z]{2} \d{1,2}, \d{4}$/);

    // Deposit recovery without benefit letter includes income-based $57–$102 fee waiver guidance
    await page.goto("/or/renters/deposit/no/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-steps")).toContainText(/\$57–\$102/i);
    await expect(
      page.getByRole("link", { name: /Get small-claims fee waiver form/i })
    ).toBeVisible();

    // Question step 2: visible progress indicator + Back + Start over
    await page.goto("/or/benefits/renewal/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-step-progress")).toContainText("Question 2 of 2");
    await expect(page.locator(".cd-back-link")).toContainText("Back");
    await expect(page.locator(".cd-chip-reset")).toContainText("Start over");

    // ID records steps 3 & 4 show Free, $30 license / $40 ID, and 1-2 day SSA wait
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-pass").first()).toContainText(/Free/i);
    await expect(page.locator(".cd-pass").first()).toContainText("$30 license / $40 ID");
    await expect(page.locator(".cd-pass").first()).toContainText(
      /Wait 1–2 days/i
    );

    // State hub page (/or/): single "Helping someone?" link
    await page.goto("/or/", { waitUntil: "networkidle" });
    const homeBodyText = await page.locator("body").innerText();
    const homeHelpingCount = (homeBodyText.match(/Helping someone\?/g) ?? []).length;
    expect(homeHelpingCount).toBe(1);

    // About page: steward the Editor, email contact editor@civicdesk.net, deduplicated links, plain-language privacy
    await page.goto("/about/", { waitUntil: "networkidle" });
    await expect(page.locator("main")).toContainText("the Editor");
    await expect(page.locator("main")).toContainText("editor@civicdesk.net");
    await expect(
      page.locator('main a[href*="github.com/radiofreelove/civicdesk"]')
    ).toHaveCount(1);
    await expect(page.locator('main a[href^="mailto:"]')).toHaveCount(1);
    await expect(page.locator("main")).not.toContainText("no-referrer");

    // Open rules page: TOC anchors resolve to real DOM elements
    await page.goto("/open/", { waitUntil: "networkidle" });
    const tocHrefs = await page
      .locator(".cd-toc-list a")
      .evaluateAll((els) => els.map((e) => e.getAttribute("href") ?? ""));
    expect(tocHrefs.length).toBeGreaterThanOrEqual(4);
    for (const href of tocHrefs) {
      expect(href.startsWith("#")).toBe(true);
      await expect(page.locator(href)).toHaveCount(1);
    }

    // 404 recovery page offers all Oregon topics + bridges
    await page.goto("/404.html", { waitUntil: "networkidle" });
    await expect(page.locator("main .cd-tile")).toHaveCount(6);

    // Helpers guide & printable 1-page QR flyer
    await page.goto("/open/", { waitUntil: "networkidle" });
    await expect(page.locator("main")).toContainText(
      "Content-Security-Policy: default-src 'self', Referrer-Policy: no-referrer"
    );

    await page.goto("/or/helpers/", { waitUntil: "networkidle" });
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveCount(0);
    await expect(page.locator("main")).toContainText("the Editor");
    await expect(page.locator("main")).toContainText("editor@civicdesk.net");
    await expect(page.locator("main")).toContainText(/Family Law Facilitators/i);
    await expect(page.locator("main")).toContainText(/Licensed Paralegals/i);
    const helpersButtonGap = await page.evaluate(() => {
      const toolsRow = document.querySelector("main .cd-tools-row");
      const firstCard = document.querySelector("main .cd-card-stack .cd-card");
      if (!toolsRow || !firstCard) return -1;
      return (
        firstCard.getBoundingClientRect().top -
        toolsRow.getBoundingClientRect().bottom
      );
    });
    expect(helpersButtonGap).toBeGreaterThanOrEqual(12);
    await page.getByRole("link", { name: /Open printable 1-page flyer/i }).click();
    await expect(page).toHaveURL(/\/or\/helpers\/flyer\/$/);
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveCount(0);
    await expect(page.locator('svg.cd-qr-svg[role="img"]')).toBeVisible();
    await expect(page.locator(".cd-flyer")).toContainText("civicdesk.net");
  });

  test("low-end mobile (360px) at 100% and 200% text zoom has zero overflow and keeps Quick Exit visible above the fold", async ({
    page,
  }) => {
    const mobileRoutes = [
      "/",
      "/or/",
      "/wa/",
      "/ut/",
      "/or/bridges/",
      "/or/bridges/snap/",
      "/or/bridges/protective_order/",
      "/or/benefits/",
      "/or/benefits/renewal/expansion_19_64/",
      "/or/renters/",
      "/or/renters/eviction_notice/nonpayment/yes/",
      "/or/renters/eviction_court/yes/",
      "/or/family/",
      "/or/family/served_papers/yes/",
      "/or/id-records/",
      "/or/safety-options/",
      "/wa/renters/eviction_court/yes/",
      "/ut/renters/eviction_court/yes/",
      "/or/helpers/",
      "/or/helpers/flyer/",
      "/about/",
      "/open/",
    ];

    await page.setViewportSize({ width: 360, height: 800 });

    for (const route of mobileRoutes) {
      await page.goto(route, { waitUntil: "networkidle" });

      const overflow100 = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth
      );
      expect(overflow100, `${route} at 360px 100%`).toBeLessThanOrEqual(0);

      if (SAFETY_ROUTES.has(route)) {
        const exitBox = await page.locator(".cd-exit-btn").boundingBox();
        expect(exitBox, `${route} Quick Exit visible`).not.toBeNull();
        expect(exitBox!.y).toBeGreaterThanOrEqual(0);
        expect(exitBox!.y + exitBox!.height).toBeLessThanOrEqual(800);
        expect(exitBox!.height).toBeGreaterThanOrEqual(43.5);
      }

      // Simulate 200% user text scaling via CSSOM (respecting strict style-src 'self')
      await page.evaluate(() => {
        const sheet = document.styleSheets[0];
        sheet.insertRule("html { font-size: 200% !important; }", sheet.cssRules.length);
      });
      const overflow200 = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth
      );
      expect(overflow200, `${route} at 360px 200% zoom`).toBeLessThanOrEqual(0);
    }
  });

  test("OS dark mode (prefers-color-scheme: dark) passes WCAG 2.2 AA + AAA 7:1 contrast, preserves QR white quiet zone, locks print to paper, and uses zero storage", async ({
    page,
    context,
  }) => {
    test.slow();
    const thirdPartyRequests: string[] = [];
    page.on("request", (req) => {
      const url = req.url();
      if (
        !url.startsWith("http://127.0.0.1:4173") &&
        !url.startsWith("data:") &&
        !url.startsWith("blob:")
      ) {
        thirdPartyRequests.push(url);
      }
    });

    await page.emulateMedia({ colorScheme: "dark" });

    const darkRoutes = [
      "/",
      "/or/",
      "/wa/",
      "/ut/",
      "/or/renters/",
      "/or/renters/eviction_notice/nonpayment/yes/",
      "/or/renters/eviction_court/yes/",
      "/or/family/",
      "/or/family/served_papers/yes/",
      "/or/benefits/renewal/expansion_19_64/",
      "/or/id-records/",
      "/or/safety-options/",
      "/or/bridges/",
      "/wa/bridges/",
      "/ut/bridges/",
      "/open/",
      "/about/",
      "/or/helpers/flyer/",
      "/404.html",
    ];

    for (const route of darkRoutes) {
      await page.goto(route, { waitUntil: "networkidle" });

      const bodyBg = await page.evaluate(
        () => getComputedStyle(document.body).backgroundColor
      );
      expect(bodyBg, `${route} dark background`).toBe("rgb(11, 18, 32)");

      const axeResults = await new AxeBuilder({ page })
        .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"])
        .withRules(["color-contrast-enhanced"])
        .analyze();
      expect(
        axeResults.violations,
        `Dark mode axe violations on ${route}: ${JSON.stringify(axeResults.violations, null, 2)}`
      ).toEqual([]);

      if (route === "/or/helpers/flyer/") {
        const qrBg = await page
          .locator(".cd-qr-box")
          .evaluate((el) => getComputedStyle(el).backgroundColor);
        expect(qrBg).toBe("rgb(255, 255, 255)");
        const flyerColors = await page.locator(".cd-flyer").evaluate((el) => {
          const s = getComputedStyle(el);
          return { bg: s.backgroundColor, color: s.color };
        });
        expect(flyerColors.bg).toBe("rgb(255, 255, 255)");
        expect(flyerColors.color).toBe("rgb(15, 23, 42)");
      }
    }

    // Verify Layer 2 precedence: OS dark mode + @media print locks cleanly to crisp paper
    await page.goto("/or/renters/eviction_notice/nonpayment/yes/", {
      waitUntil: "networkidle",
    });
    await page.emulateMedia({ colorScheme: "dark", media: "print" });
    const printColors = await page.evaluate(() => ({
      bodyBg: getComputedStyle(document.body).backgroundColor,
      bodyInk: getComputedStyle(document.body).color,
      passBg: getComputedStyle(document.querySelector(".cd-pass")!).backgroundColor,
    }));
    expect(printColors.bodyBg).toBe("rgb(255, 255, 255)");
    expect(printColors.bodyInk).toBe("rgb(0, 0, 0)");
    expect(printColors.passBg).toBe("rgb(255, 255, 255)");

    expect(thirdPartyRequests).toEqual([]);
    expect(await context.cookies()).toEqual([]);
    const storageCount = await page.evaluate(
      () => window.localStorage.length + window.sessionStorage.length
    );
    expect(storageCount).toBe(0);
  });

  test("RAM-only ThemeSwitcher (System, Solar Auto, Light, Dark) meets 44x44px targets, keyboard Escape, zero storage, and print lock", async ({
    page,
    context,
  }) => {
    const thirdPartyRequests: string[] = [];
    page.on("request", (req) => {
      const url = req.url();
      if (
        !url.startsWith("http://127.0.0.1:4173") &&
        !url.startsWith("data:") &&
        !url.startsWith("blob:")
      ) {
        thirdPartyRequests.push(url);
      }
    });

    await page.goto("/or/renters/eviction_notice/nonpayment/yes/", {
      waitUntil: "networkidle",
    });

    const menu = page.locator("[data-cd-theme-menu]");
    const trigger = menu.locator(".cd-theme-trigger");
    const label = menu.locator("[data-cd-theme-label]");
    const status = menu.locator("[data-cd-theme-status]");

    await expect(label).toHaveText("Theme: System");
    await trigger.click();

    // Every option button meets >= 44x44px touch target floor with visible text
    const optionAudit = await page.evaluate(() => {
      return Array.from(document.querySelectorAll(".cd-theme-option")).map((el) => {
        const r = el.getBoundingClientRect();
        return {
          text: (el.textContent ?? "").trim(),
          width: r.width,
          height: r.height,
        };
      });
    });
    expect(optionAudit).toHaveLength(4);
    for (const opt of optionAudit) {
      expect(opt.text.length).toBeGreaterThan(3);
      expect(opt.width).toBeGreaterThanOrEqual(43.5);
      expect(opt.height).toBeGreaterThanOrEqual(43.5);
    }

    // Switch to Dark mode in RAM
    await page.locator('[data-cd-theme-choice="dark"]').click();
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
    await expect(page.locator('meta[name="color-scheme"]')).toHaveAttribute(
      "content",
      "dark"
    );
    await expect(label).toHaveText("Theme: Dark");
    expect(
      await page.evaluate(() => getComputedStyle(document.body).backgroundColor)
    ).toBe("rgb(11, 18, 32)");

    const darkAxe = await new AxeBuilder({ page })
      .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"])
      .withRules(["color-contrast-enhanced"])
      .analyze();
    expect(darkAxe.violations, JSON.stringify(darkAxe.violations, null, 2)).toEqual(
      []
    );

    // Explicit Dark mode still locks to crisp black-on-white under @media print
    await page.emulateMedia({ media: "print" });
    const explicitDarkPrint = await page.evaluate(() => ({
      bodyBg: getComputedStyle(document.body).backgroundColor,
      bodyInk: getComputedStyle(document.body).color,
      passBg: getComputedStyle(document.querySelector(".cd-pass")!).backgroundColor,
    }));
    expect(explicitDarkPrint.bodyBg).toBe("rgb(255, 255, 255)");
    expect(explicitDarkPrint.bodyInk).toBe("rgb(0, 0, 0)");
    expect(explicitDarkPrint.passBg).toBe("rgb(255, 255, 255)");
    await expect(menu).toBeHidden();
    await page.emulateMedia({ media: "screen" });

    // Switch to offline NOAA Solar Auto
    await trigger.click();
    await page.locator('[data-cd-theme-choice="solar"]').click();
    await expect(label).toHaveText("Theme: Solar");
    const solarTheme = await page.locator("html").getAttribute("data-theme");
    expect(["light", "dark"]).toContain(solarTheme);
    await trigger.click();
    await expect(status).toContainText(/Solar Auto \((Dark|Light)/);
    await expect(status).toContainText(/(Sunrise|Sunset)/);
    await expect(status).toContainText(/not saved/i);

    // Escape closes menu and returns focus to trigger
    await page.keyboard.press("Escape");
    expect(await menu.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);
    expect(
      await page.evaluate(
        () => document.activeElement?.classList.contains("cd-theme-trigger") ?? false
      )
    ).toBe(true);

    // Light mode & System default reset
    await trigger.click();
    await page.locator('[data-cd-theme-choice="light"]').click();
    await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
    await expect(label).toHaveText("Theme: Light");

    await trigger.click();
    await page.locator('[data-cd-theme-choice="system"]').click();
    expect(await page.locator("html").getAttribute("data-theme")).toBeNull();
    await expect(page.locator('meta[name="color-scheme"]')).toHaveAttribute(
      "content",
      "light dark"
    );
    await expect(label).toHaveText("Theme: System");

    // Zero storage, zero cookies, zero third-party network calls after all transitions
    expect(thirdPartyRequests).toEqual([]);
    expect(await context.cookies()).toEqual([]);
    const storageCount = await page.evaluate(
      () => window.localStorage.length + window.sessionStorage.length
    );
    expect(storageCount).toBe(0);
  });

  test("split Oregon statutory vs Federal postal calendar flags ORS 174.120 Friday-after-Thanksgiving and USPS Columbus Day", async ({
    page,
  }) => {
    await page.goto("/or/renters/eviction_notice/nonpayment/yes/", {
      waitUntil: "networkidle",
    });

    const input = page.locator("[data-cd-date-input]").first();
    const preview = page.locator("[data-cd-deadline-preview]").first();
    const mailCheckbox = page.locator("[data-cd-mail-extra-for]").first();

    // 2026-11-17 + 10 calendar days = Fri, Nov 27, 2026 (Friday after Thanksgiving)
    await input.fill("2026-11-17");
    await expect(preview).toContainText("Fri, Nov 27, 2026");
    await expect(preview).toContainText(/ORS 174\.120/i);

    // 2026-09-29 + 10 days + 3 mailed days = Mon, Oct 12, 2026 (USPS Columbus Day)
    await input.fill("2026-09-29");
    await mailCheckbox.check();
    await expect(preview).toContainText("Mon, Oct 12, 2026");
    await expect(preview).toContainText(/USPS postal holiday/i);
  });

  test("tab-RAM theme selection (Dark, Light, Solar Auto) persists across multi-page prompt clicks with zero storage and wipes on Quick Exit", async ({
    page,
    context,
  }) => {
    // 1. Start on Oregon hub with OS Light and verify unrelated window.name is safely ignored
    await page.emulateMedia({ colorScheme: "light" });
    await page.goto("/or/", { waitUntil: "networkidle" });
    await page.evaluate(() => {
      window.name = "unrelated-external-tab";
    });
    await page.reload({ waitUntil: "networkidle" });
    expect(await page.locator("html").getAttribute("data-theme")).toBeNull();
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: System");

    // 2. Select Dark mode on Oregon hub, then tap through Renters triage prompts -> Action Pass
    await page.locator(".cd-theme-trigger").click();
    await page.locator('[data-cd-theme-choice="dark"]').click();
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

    await page.locator('a[href="/or/renters/"]').first().click();
    await page.waitForURL("**/or/renters/");
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Dark");
    expect(
      await page.evaluate(() => getComputedStyle(document.body).backgroundColor)
    ).toBe("rgb(11, 18, 32)");

    await page.locator('a[href="/or/renters/eviction_notice/"]').first().click();
    await page.waitForURL("**/or/renters/eviction_notice/");
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Dark");

    await page.locator('a[href="/or/renters/eviction_notice/nonpayment/"]').first().click();
    await page.waitForURL("**/or/renters/eviction_notice/nonpayment/");
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

    await page.locator('a[href="/or/renters/eviction_notice/nonpayment/yes/"]').first().click();
    await page.waitForURL("**/or/renters/eviction_notice/nonpayment/yes/");
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Dark");
    await expect(page.locator('[data-cd-theme-choice="dark"]')).toHaveAttribute(
      "aria-pressed",
      "true"
    );

    // 3. Switch to Light mode under OS Dark and click to Bridges -> Light must stick
    await page.emulateMedia({ colorScheme: "dark" });
    await page.locator(".cd-theme-trigger").click();
    await page.locator('[data-cd-theme-choice="light"]').click();
    await expect(page.locator("html")).toHaveAttribute("data-theme", "light");

    await page.locator('nav.cd-nav a[href="/or/bridges/"]').click();
    await page.waitForURL("**/or/bridges/");
    await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Light");
    expect(
      await page.evaluate(() => getComputedStyle(document.body).backgroundColor)
    ).toBe("rgb(247, 248, 250)");

    // Browser Back should sync to the latest tab theme (Light)
    await page.goBack({ waitUntil: "networkidle" });
    await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Light");

    // 4. Switch to Solar Auto and click to About -> Solar Auto must stick with live NOAA status
    await page.locator(".cd-theme-trigger").click();
    await page.locator('[data-cd-theme-choice="solar"]').click();
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Solar");

    await page.locator('nav.cd-nav a[href="/about/"]').click();
    await page.waitForURL("**/about/");
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: Solar");
    const solarApplied = await page.locator("html").getAttribute("data-theme");
    expect(["light", "dark"]).toContain(solarApplied);
    await page.locator(".cd-theme-trigger").click();
    await expect(page.locator("[data-cd-theme-status]")).toContainText(
      /Solar Auto \((Dark|Light)/
    );
    await expect(page.locator('[data-cd-theme-choice="solar"]')).toHaveAttribute(
      "aria-pressed",
      "true"
    );

    // 5. Switch back to System -> clears window.name and follows OS across clicks
    await page.locator('[data-cd-theme-choice="system"]').click();
    expect(await page.evaluate(() => window.name)).toBe("");
    await page.locator('nav.cd-nav a[href="/or/"]').click();
    await page.waitForURL(/\/or\/$/);
    expect(await page.locator("html").getAttribute("data-theme")).toBeNull();
    await expect(page.locator("[data-cd-theme-label]")).toHaveText("Theme: System");

    // 6. Select Dark mode, enter safety route, trigger Quick Exit -> window.name wiped immediately
    await page.locator(".cd-theme-trigger").click();
    await page.locator('[data-cd-theme-choice="dark"]').click();
    await page.locator('a[href="/or/safety-options/"]').first().click();
    await page.waitForURL("**/or/safety-options/");
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

    await page.route("https://www.weather.gov/**", (route) =>
      route.fulfill({ status: 200, contentType: "text/html", body: "<html><body>Weather</body></html>" })
    );
    await page.locator(".cd-exit-btn").click();
    await page.waitForURL("https://www.weather.gov/**");
    expect(await page.evaluate(() => window.name)).toBe("");

    // 7. Zero cookies, zero localStorage, zero sessionStorage across entire multi-page flow
    expect(await context.cookies()).toEqual([]);
    await page.goto("/", { waitUntil: "networkidle" });
    const storageCount = await page.evaluate(
      () => window.localStorage.length + window.sessionStorage.length
    );
    expect(storageCount).toBe(0);
  });

  test("flyer stays light paper in Dark mode and representative routes avoid em-dashes and spaced en-dashes", async ({
    page,
  }) => {
    await page.emulateMedia({ colorScheme: "dark" });
    await page.goto("/or/helpers/flyer/", { waitUntil: "networkidle" });
    const flyerColors = await page.locator(".cd-flyer").evaluate((el) => {
      const s = getComputedStyle(el);
      return { bg: s.backgroundColor, color: s.color };
    });
    expect(flyerColors.bg).toBe("rgb(255, 255, 255)");
    expect(flyerColors.color).toBe("rgb(15, 23, 42)");

    const routes = [
      "/",
      "/or/",
      "/wa/",
      "/ut/",
      "/or/benefits/",
      "/or/benefits/renewal/expansion_19_64/",
      "/or/benefits/denial/",
      "/or/renters/eviction_court/yes/",
      "/or/renters/eviction_sealing/",
      "/or/renters/deposit/yes/",
      "/or/renters/deposit/no/",
      "/or/family/",
      "/or/family/served_papers/yes/",
      "/or/family/child_support/yes/",
      "/or/id-records/",
      "/or/safety-options/",
      "/or/bridges/",
      "/wa/bridges/",
      "/ut/bridges/",
      "/open/",
      "/about/",
      "/or/helpers/",
      "/or/helpers/flyer/",
    ];
    for (const route of routes) {
      await page.goto(route, { waitUntil: "networkidle" });
      const title = await page.title();
      const bodyText = await page.locator("body").innerText();
      expect(title, `${route} title em-dash`).not.toContain("\u2014");
      expect(title, `${route} title spaced en-dash`).not.toContain(" \u2013 ");
      expect(bodyText, `${route} body em-dash`).not.toContain("\u2014");
      expect(bodyText, `${route} body spaced en-dash`).not.toContain(" \u2013 ");
    }
  });

  test("Workstream 0 & Phase 2 E2E: /v1/, redirects, 404, Algedonic prefill, Drift Log, safety notice pageshow wipe & portal transfer", async ({
    page,
    context,
  }) => {
    // 1. /v1, /v1/, /v1/forms.json, /v1/drift.json and all _redirects
    for (const [src, dest] of [
      ["/v1", "/v1/index.json"],
      ["/v1/", "/v1/index.json"],
      ["/start", "/"],
      ["/medicaid/", "/or/benefits/"],
      ["/id-records/", "/or/id-records/"],
      ["/or/safety-lease", "/or/safety-options/"],
      ["/or/lease-options", "/or/safety-options/"],
    ] as const) {
      const noFollow = await page.request.get(src, { maxRedirects: 0 });
      expect(noFollow.status(), `${src} redirect status`).toBe(301);
      expect(noFollow.headers().location, `${src} redirect target`).toBe(dest);
    }

    const v1Index = await page.request.get("/v1/");
    expect(v1Index.status()).toBe(200);
    const v1Json = (await v1Index.json()) as {
      steward?: { name?: string; contact_email?: string };
      drift_log_count?: number;
      forms?: unknown[];
    };
    expect(v1Json.steward).toEqual({
      name: "The Editor",
      contact_email: "editor@civicdesk.net",
    });
    expect(v1Json.drift_log_count).toBeGreaterThanOrEqual(4);
    expect((v1Json.forms ?? []).length).toBeGreaterThanOrEqual(7);

    const driftRes = await page.request.get("/v1/drift.json");
    expect(driftRes.status()).toBe(200);
    const driftJson = (await driftRes.json()) as { drift_entries?: unknown[] };
    expect((driftJson.drift_entries ?? []).length).toBeGreaterThanOrEqual(4);

    // 2. Root and nested 404 pages render cleanly with HTTP 404 and valid CSS link
    for (const missingRoute of ["/missing-page", "/or/missing-page"]) {
      const resp = await page.goto(missingRoute, { waitUntil: "networkidle" });
      expect(resp?.status(), `${missingRoute} HTTP status`).toBe(404);
      await expect(page.locator("h1")).toContainText("Page not found");
      const cssBg = await page.evaluate(() => getComputedStyle(document.body).backgroundColor);
      expect(cssBg).not.toBe("rgba(0, 0, 0, 0)");
    }

    // 3. Open Rules Drift Log renders all 4 entries and links to /v1/drift.json
    await page.goto("/open/", { waitUntil: "networkidle" });
    await expect(page.locator("#drift")).toContainText("Verified agency & counter drift log");
    await expect(page.locator("#drift")).toContainText("OR-FAM-01");
    await expect(page.locator("#drift")).toContainText("OR-RENT-14");

    // 4. Algedonic links on safety_sensitive pages omit workflow, Page, and citation prefill
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    const proofDrawer = page.locator('[data-cd-branch-item="0"] .cd-details').last();
    await proofDrawer.locator("summary").click();
    const expectedBlankIssue =
      "https://github.com/radiofreelove/civicdesk/issues/new?template=rule-mismatch.yml";
    const drawerIssueHref = await proofDrawer
      .locator('a:has-text("report on GitHub")')
      .getAttribute("href");
    const footerIssueHref = await page
      .locator('footer a:has-text("Report on GitHub")')
      .getAttribute("href");
    expect(drawerIssueHref).toBe(expectedBlankIssue);
    expect(footerIssueHref).toBe(expectedBlankIssue);

    const drawerMailHref = await proofDrawer.locator('a[href^="mailto:"]').getAttribute("href");
    const footerMailHref = await page.locator('footer a[href^="mailto:"]').getAttribute("href");
    for (const mailHref of [drawerMailHref, footerMailHref]) {
      expect(mailHref).toMatch(/^mailto:editor@civicdesk\.net\?/);
      expect(mailHref).toContain("no%20personal%20details");
      expect(mailHref).not.toContain("us-or-id-records-core");
      expect(mailHref).not.toContain("/or/id-records/");
      expect(mailHref).not.toContain("Page%3A");
      expect(mailHref).not.toContain("Rule%20cited");
    }

    // 5. Safety notice +3d ORS 90.155 toggle, forwarding address withheld, and pageshow persisted wipe
    await page.goto("/or/safety-options/", { waitUntil: "networkidle" });
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "End lease early" }).click();
    const leasePkt = page.locator('[data-cd-branch-item="1"] [data-cd-packet="true"]');
    await leasePkt.locator("summary").click();
    await expect(leasePkt.locator('[data-cd-withheld-list="true"]')).toContainText("Withheld");
    await leasePkt.locator('input[data-cd-vault-field="tenant_full_name"]').fill("Jordan Lee");
    await leasePkt.locator('input[id$="mail"]').check();
    await expect(leasePkt.locator('[data-cd-notice-preview="true"]')).toContainText("ORS 90.155");

    // Trigger persisted pageshow restore -> wipes both DOM field and RAM Vault
    await page.evaluate(() => {
      window.dispatchEvent(new PageTransitionEvent("pageshow", { persisted: true }));
    });
    await expect(
      leasePkt.locator('input[data-cd-vault-field="tenant_full_name"]')
    ).toHaveValue("");

    // 6. Portal Transfer Sheet 1-to-1 copy on OHP renewal + non-safety prefill still active
    await page.goto("/or/benefits/renewal/expansion_19_64/", { waitUntil: "networkidle" });
    const nonSafetyIssueHref = await page
      .locator('footer a:has-text("Report on GitHub")')
      .getAttribute("href");
    expect(nonSafetyIssueHref).toContain("workflow=us-or-benefits-core");
    expect(nonSafetyIssueHref).toContain("Rule+mismatch%3A+us-or-benefits-core");
    const portalPkt = page.locator('[data-cd-packet="true"]');
    await portalPkt.locator("summary").click();
    await expect(portalPkt.locator('[data-cd-transfer-list="true"]')).toContainText("ONE Screen 1");

    // 7. Verify zero cookies, Web Storage, or IndexedDB written across route & safety flows
    expect(await context.cookies()).toEqual([]);
    const clientStorageAudit = await page.evaluate(async () => {
      const dbs = typeof indexedDB.databases === "function" ? await indexedDB.databases() : [];
      return {
        localLen: window.localStorage.length,
        sessionLen: window.sessionStorage.length,
        dbCount: dbs.length,
      };
    });
    expect(clientStorageAudit).toEqual({ localLen: 0, sessionLen: 0, dbCount: 0 });
  });

  test("Phase 2 E2E: lazy vault-packet load, open-drawer Axe WCAG, OOTS PDF prefill & Web Crypto .civicbundle", async ({
    page,
    context,
  }) => {
    // Lazy-load vault-packet module on demand + OOTS Minimal-Disclosure + real %PDF- + Web Crypto .civicbundle
    const fetchedUrls: string[] = [];
    page.on("request", (req) => fetchedUrls.push(new URL(req.url()).pathname));

    await page.goto("/or/family/served_papers/yes/", { waitUntil: "networkidle" });
    expect(fetchedUrls.some((u) => u.includes("vault-packet"))).toBe(false);

    const pktDetails = page.locator('[data-cd-packet="true"]').first();
    await pktDetails.locator("summary").click();
    await expect(pktDetails.locator('[data-cd-disclosure-preview="true"]')).toBeVisible();

    // Layer 2 cleanup: no duplicate "included" chips; each disclosed field renders once,
    // optional include/omit checkbox sits on its label row with a >=44px target.
    await expect(pktDetails.locator(".cd-pkt-chip, [data-cd-included-chips]")).toHaveCount(0);
    const fieldRows = pktDetails.locator("[data-cd-pkt-field-row]");
    expect(await fieldRows.count()).toBeGreaterThan(0);
    for (const fid of await pktDetails
      .locator("[data-cd-withheld-list] ~ *, [data-cd-pkt-field-row]")
      .evaluateAll((els) => els.map((e) => (e as HTMLElement).dataset.cdPktFieldRow).filter(Boolean))) {
      await expect(pktDetails.locator(`[data-cd-pkt-field-row="${fid}"]`)).toHaveCount(1);
    }
    const optInclude = pktDetails.locator("input[data-cd-pkt-include]");
    console.log(`packet include toggles on first packet: ${await optInclude.count()}`);
    if ((await optInclude.count()) > 0) {
      const firstInc = optInclude.first();
      const fid = (await firstInc.getAttribute("data-cd-pkt-include"))!;
      await expect(firstInc).toHaveAccessibleName(/^Include \S/);
      const incBox = await pktDetails.locator("label.cd-pkt-include").first().boundingBox();
      expect(incBox!.width).toBeGreaterThanOrEqual(44);
      expect(incBox!.height).toBeGreaterThanOrEqual(44);
      await firstInc.uncheck();
      await expect(pktDetails.locator(`[data-cd-vault-field="${fid}"]`)).toHaveCount(0);
      await expect(pktDetails.locator(`[data-cd-pkt-field-row="${fid}"]`)).toHaveCount(1);
      await expect(pktDetails.locator(`input[data-cd-pkt-include="${fid}"]`)).toBeFocused();
      await pktDetails.locator(`input[data-cd-pkt-include="${fid}"]`).check();
      await expect(pktDetails.locator(`[data-cd-vault-field="${fid}"]`)).toHaveCount(1);
    }
    expect(fetchedUrls.some((u) => u.includes("vault-packet"))).toBe(true);

    const openPktAxe = await new AxeBuilder({ page })
      .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"])
      .withRules(["color-contrast-enhanced"])
      .analyze();
    expect(openPktAxe.violations).toEqual([]);

    // Deemed wage fields must be withheld under ORS 21.682 benefit deeming
    await expect(pktDetails.locator('[data-cd-withheld-list="true"]')).toContainText(
      "ORS 21.682"
    );
    await pktDetails.locator('input[data-cd-vault-field="applicant_full_name"]').fill("Alex Rivera");
    await pktDetails.locator('input[data-cd-vault-field="county_circuit_court"]').fill("Multnomah");
    await pktDetails.locator('input[data-cd-vault-field="case_or_filing_type"]').fill("26DR00123");

    // Prep sheet + verified, untouched OJD official PDF merge download
    const [pdfDownload] = await Promise.all([
      page.waitForEvent("download"),
      pktDetails.locator('[data-cd-download-pdf="true"]').click(),
    ]);
    const pdfPath = await pdfDownload.path();
    expect(pdfPath).toBeTruthy();
    const pdfBytes = fs.readFileSync(pdfPath!);
    expect(pdfBytes.subarray(0, 5).toString("latin1")).toBe("%PDF-");
    const parsedPdf = await PDFDocument.load(pdfBytes);
    expect(parsedPdf.getPageCount()).toBeGreaterThan(1);
    // Option (A) honest prep sheet: no fillable fields or coordinate overlays;
    // box-by-box answers on page 1, untouched OJD form pages appended after.
    expect(pdfDownload.suggestedFilename()).toBe(
      "or-ojd-fee-waiver-prep-sheet-and-blank-form.pdf"
    );
    const pdfForm = parsedPdf.getForm();
    expect(pdfForm.getFields().some((f) => f.getName() === "applicant_full_name")).toBe(false);
    expect(pdfForm.getFields().some((f) => f.getName() === "monthly_gross_wages")).toBe(false);
    await expect(pktDetails.locator('[data-cd-download-pdf="true"]')).toHaveText(
      /Download prep sheet \+ blank court form/
    );

    // Web Crypto PBKDF2-SHA256 600,000-iter AES-256-GCM .civicbundle export -> wrong pass -> tampered -> valid unlock
    await pktDetails.locator('summary:has-text(".civicbundle")').click();
    await pktDetails.locator('input[data-cd-bundle-passphrase="true"]').fill("correct-horse-2026");
    const [bundleDownload] = await Promise.all([
      page.waitForEvent("download"),
      pktDetails.locator('[data-cd-export-bundle="true"]').click(),
    ]);
    const bundlePath = await bundleDownload.path();
    const bundleText = fs.readFileSync(bundlePath!, "utf8");
    const bundleJson = JSON.parse(bundleText) as {
      format: string;
      kdf: string;
      iterations: number;
      cipher: string;
      ciphertext_b64: string;
    };
    expect(bundleJson.format).toBe("civicbundle-v1");
    expect(bundleJson.kdf).toBe("PBKDF2-SHA256");
    expect(bundleJson.iterations).toBe(600000);
    expect(bundleJson.cipher).toBe("AES-256-GCM");

    // Wipe vault RAM & verify input clears
    await pktDetails.locator('[data-cd-wipe-vault="true"]').click();
    await expect(
      pktDetails.locator('input[data-cd-vault-field="applicant_full_name"]')
    ).toHaveValue("");

    // Wrong passphrase must fail cleanly
    await pktDetails.locator('input[data-cd-bundle-passphrase="true"]').fill("wrong-passphrase-1");
    await pktDetails.locator('input[data-cd-import-bundle="true"]').setInputFiles(bundlePath!);
    await expect(pktDetails.locator(".cd-copy-status").first()).toContainText(/Unlock failed/i);

    // Tampered ciphertext must fail cleanly
    const tamperedPath = `${bundlePath}.tampered.civicbundle`;
    const tampered = { ...bundleJson, ciphertext_b64: "AAAA" + bundleJson.ciphertext_b64.slice(4) };
    fs.writeFileSync(tamperedPath, JSON.stringify(tampered), "utf8");
    await pktDetails.locator('input[data-cd-bundle-passphrase="true"]').fill("correct-horse-2026");
    await pktDetails.locator('input[data-cd-import-bundle="true"]').setInputFiles(tamperedPath);
    await expect(pktDetails.locator(".cd-copy-status").first()).toContainText(/Unlock failed/i);
    fs.rmSync(tamperedPath, { force: true });

    // Correct passphrase restores RAM facts into inputs
    await pktDetails.locator('input[data-cd-bundle-passphrase="true"]').fill("correct-horse-2026");
    await pktDetails.locator('input[data-cd-import-bundle="true"]').setInputFiles(bundlePath!);
    await expect(
      pktDetails.locator('input[data-cd-vault-field="applicant_full_name"]')
    ).toHaveValue("Alex Rivera");

    // Verify zero cookies, Web Storage, or IndexedDB written during PDF/crypto operations
    expect(await context.cookies()).toEqual([]);
    const clientStorageAudit = await page.evaluate(async () => {
      const dbs = typeof indexedDB.databases === "function" ? await indexedDB.databases() : [];
      return {
        localLen: window.localStorage.length,
        sessionLen: window.sessionStorage.length,
        dbCount: dbs.length,
      };
    });
    expect(clientStorageAudit).toEqual({ localLen: 0, sessionLen: 0, dbCount: 0 });
  });

  test("no-JS fallback inside Packet & form prep exposes blank PDF links, plain-English summary, and hides inert JS print buttons", async ({
    browser,
  }) => {
    const context = await browser.newContext({ javaScriptEnabled: false });
    const page = await context.newPage();
    await page.goto("/or/family/served_papers/yes/", { waitUntil: "domcontentloaded" });
    await expect(page.locator('[data-cd-pass-print="true"]')).toBeHidden();
    const pkt = page.locator('[data-cd-packet="true"]');
    await pkt.locator("summary").click();
    await expect(pkt).toContainText("unneeded items left out by law");
    await expect(pkt).not.toContainText(/browser RAM|RAM only/i);
    const pdfLink = pkt.locator('a[href="/assets/forms/Gen-FeeWaiver-Applic-Decl.pdf"]');
    await expect(pdfLink).toBeVisible();
    await context.close();
  });

  test("QC comprehension, journey, and packet polish checks (Items 1-4, 6, 8, 9, 11-16)", async ({
    page,
  }) => {
    // Item 4: benefit letter -> bridges -> fee waivers chain on state hub & benefits index
    await page.goto("/or/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-chain-note")).toContainText(
      /Reuse one benefit letter to skip checks and fees\./i
    );
    await page.goto("/or/benefits/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-scope-note")).toContainText(
      /Reuse one benefit letter to skip checks and fees\./i
    );

    // Item 1: bridge defined on /or/bridges/, bridges mentioned on /or/helpers/ & /or/helpers/flyer/
    await page.goto("/or/bridges/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-lead")).toContainText(
      /A bridge lets one document prove the same fact/i
    );
    await page.goto("/or/helpers/", { waitUntil: "networkidle" });
    await expect(page.locator("main")).toContainText(/legal bridges/i);
    await expect(page.locator("main")).toContainText(/Name & ID/i);
    await expect(page.locator("main")).toContainText(/buttons directly above the pass/i);
    await expect(page.locator("main")).toContainText(/Copy cover slip/i);
    await page.goto("/or/helpers/flyer/", { waitUntil: "networkidle" });
    await expect(page.locator("main")).toContainText(/Legal bridges/i);
    await expect(page.locator("main")).toContainText(/Action passes/i);

    // Items 2, 3, 13, 14, 15, 16 on eviction_notice/nonpayment/yes
    await page.goto("/or/renters/eviction_notice/nonpayment/yes/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-pass-purpose")).toHaveText(
      "Your pass checklist: print or show at the counter."
    );
    await expect(page.locator('[data-cd-pass-print="true"]')).toBeVisible();
    // Item 13: unified day 5-7 across calculator, cover slip, and legal drawer
    const evicHtml = await page.content();
    expect(evicHtml).toContain("day 5\u20137");
    expect(evicHtml).not.toContain("day 5+");

    // Item 14, 15, 9: Form packet prep shows no empty loading message, renders per-line preview respecting withholding, and explains .civicbundle
    const pkt = page.locator('[data-cd-packet="true"]');
    await expect(pkt.locator("summary")).toContainText("Form packet prep (optional)");
    await pkt.locator("summary").click();
    await expect(pkt).not.toContainText("Loading form rules from self");
    await expect(pkt.locator('[data-cd-benefit-deem-toggle="true"]')).toHaveCount(1);
    await expect(pkt.locator('[data-cd-form-heading="true"]')).toHaveText(
      "Oregon Court Fee Deferral or Waiver Packet (ORS 21.682; ORS 21.685)"
    );
    await expect(pkt.locator('[data-cd-disclosure-preview="true"]')).toContainText(
      /Protected: \d+ unneeded items left out, \d+ lines filled below/
    );
    await pkt.locator('input[data-cd-vault-field="applicant_full_name"]').fill("Jordan Lee");
    const previewList = pkt.locator('[data-cd-packet-preview="true"]');
    await expect(previewList).toContainText("Jordan Lee");
    await expect(previewList.locator('[data-cd-preview-field="monthly_gross_wages"]')).toHaveCount(0);
    await pkt.locator('summary:has-text(".civicbundle")').click();
    await expect(pkt.locator('[data-cd-bundle-help="true"]')).toContainText(
      /encrypted on this device.*CivicDesk never sees or stores it/i
    );
    const passDescribedBy = await pkt
      .locator('input[data-cd-bundle-passphrase="true"]')
      .getAttribute("aria-describedby");
    expect(passDescribedBy).toBeTruthy();

    // Item 16: Change returns to Question-3 gate (/or/renters/eviction_notice/nonpayment/), not topic index
    await page.locator(".cd-scenario-change").click();
    await expect(page).toHaveURL(/\/or\/renters\/eviction_notice\/nonpayment\/$/);
    await expect(page.locator(".cd-step-progress")).toHaveText("Question 3 of 3");

    // Item 6: Security deposit pass flags past deadline and promotes Step 2 to lead
    await page.goto("/or/renters/deposit/yes/", { waitUntil: "networkidle" });
    await expect(page.locator("ol.cd-steps > li").first()).toHaveAttribute("data-cd-step-order", "1");
    await page.locator("[data-cd-date-input]").fill("2026-10-01");
    await expect(page.locator("[data-cd-deadline-preview]")).toHaveClass(/is-warning/);
    await expect(page.locator("[data-cd-deadline-preview]")).toContainText(/Deadline passed:/i);
    await expect(page.locator("[data-cd-deadline-preview]")).toContainText(/claim stage/i);
    const leadStep = page.locator("ol.cd-steps > li").first();
    await expect(leadStep).toHaveAttribute("data-cd-step-order", "2");
    await expect(leadStep).toHaveClass(/is-lead-step/);
    await expect(leadStep).toContainText(/Start here \(deadline passed\)/i);
    // Clearing date restores original step order
    await page.locator("[data-cd-date-input]").fill("");
    await expect(page.locator("ol.cd-steps > li").first()).toHaveAttribute("data-cd-step-order", "1");

    // Item 8: Passport stay guidance surfaced prominently on /or/id-records/ court-tier pass
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    const visiblePass = page.locator(".cd-branch-details[open] .cd-pass");
    await expect(visiblePass.locator(".cd-scenario-line")).toHaveCount(0);
    await expect(visiblePass.locator(".cd-auth-mixed")).toHaveText("Mixed rule types");
    await expect(visiblePass.locator(".cd-auth-sub")).toHaveText(
      "Steps below: Challenged in court \u00B7 Case-by-case \u00B7 Set by law."
    );
    await expect(visiblePass).toContainText(/Existing updated\/X passports stay valid until expiration/i);
    await expect(visiblePass.locator(".cd-step-callout-in_court")).toContainText(/Don.t mail a valid passport; DS-82\/DS-5504 require mailing it/i);

    // Item 11: Child support yes-pass explains no separate court fee-waiver form is needed
    await page.goto("/or/family/child_support/yes/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-shield-box")).toContainText(
      /No court fee-waiver form or \$301 fee needed: Oregon DOJ handles support administratively/i
    );
    await expect(page.locator(".cd-steps")).toContainText(/no separate waiver form/i);

    // Item 12 & Item 3: Exempt renewal has fallback submit step + next-stage appeal link
    await page.goto("/or/benefits/renewal/exempt_or_other/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-steps")).toContainText(/If not auto-renewed, submit renewal/i);
    await expect(page.locator('.cd-sequence-note a[href="/or/benefits/denial/"]')).toHaveText("Appeal denial");

    // Item 5: lockout_notice disambiguates court-ordered writ from landlord lockouts and routes internally to illegal_lockout
    await page.goto("/or/renters/lockout_notice/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-pass-purpose")).toHaveText(
      "Your pass checklist: print or show at the counter."
    );
    await expect(page.locator(".cd-pass-purpose")).not.toContainText(/Step 1 of 1 done/i);
    await expect(page.locator(".cd-sequence-note")).toContainText(
      /Locks changed with no court order\? Illegal under ORS 90\.375:/i
    );
    await expect(
      page.locator('.cd-sequence-note a[href="/or/renters/eviction_notice/illegal_lockout/"]')
    ).toHaveText("Illegal lockout steps");

    // Item 3: unlock/no names next stage (unlock/yes)
    await page.goto("/or/benefits/unlock/no/", { waitUntil: "networkidle" });
    await expect(page.locator('.cd-sequence-note a[href="/or/benefits/unlock/yes/"]')).toBeVisible();
  });

  test("QC continuity & packet scoping: no benefit checkbox on ORS 90.453 lease release, single citations, unified footer resource order & zero RAM jargon", async ({
    page,
  }) => {
    await page.goto("/or/safety-options/", { waitUntil: "networkidle" });
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "End lease early" }).click();
    const leaseBranch = page.locator('[data-cd-branch-item="1"]');
    await expect(leaseBranch.locator(".cd-scenario-line")).toHaveCount(0);
    const leasePkt = leaseBranch.locator('[data-cd-packet="true"]');
    await leasePkt.locator("summary").click();
    await expect(leasePkt.locator('[data-cd-benefit-deem-toggle="true"]')).toHaveCount(0);
    await expect(leasePkt).not.toContainText(/Active (?:OHP|Medicaid), SNAP, TANF, SSI, or WIC/i);
    await expect(leasePkt.locator('[data-cd-form-heading="true"]')).toHaveText(
      "14-Day Survivor Lease Release Notice (ORS 90.453; ORS 90.456)"
    );
    await expect(leasePkt).not.toContainText(/browser RAM|RAM only/i);

    for (const checkRoute of [
      "/or/benefits/denial/",
      "/or/renters/eviction_notice/nonpayment/yes/",
      "/or/family/served_papers/yes/",
      "/or/id-records/",
      "/or/safety-options/",
    ]) {
      await page.goto(checkRoute, { waitUntil: "networkidle" });
      const helpText = await page.locator(".cd-pass .cd-pass-help").first().innerText();
      expect(helpText, `${checkRoute} footer order`).toMatch(
        /^Shelter, rent & local help: call 211\s*\u00B7\s*Legal aid: Oregon Law Help$/
      );
    }
  });

  test("public discovery, CORP-safe og-card.png, canonical/OpenGraph tags, and CSP-clean scoped JSON-LD", async ({
    page,
    request,
  }) => {
    const origin = "https://civicdesk.net";

    // 1. /robots.txt: 200 text/plain, crawler-welcoming, not HTML
    const robotsRes = await request.get("/robots.txt");
    expect(robotsRes.status()).toBe(200);
    expect(robotsRes.headers()["content-type"]).toContain("text/plain");
    const robotsBody = await robotsRes.text();
    expect(robotsBody).toContain("User-agent: *");
    expect(robotsBody).toContain("Allow: /");
    expect(robotsBody).toContain(`Sitemap: ${origin}/sitemap.xml`);
    expect(robotsBody).toContain(`${origin}/llms.txt`);
    expect(robotsBody).toContain(`${origin}/v1/index.json`);
    expect(robotsBody.toLowerCase()).not.toContain("<!doctype");
    expect(robotsBody.toLowerCase()).not.toContain("<html");

    // 2. /sitemap.xml: 200 XML, parses cleanly, includes all canonical public routes, excludes 404.html and redirects
    const sitemapRes = await request.get("/sitemap.xml");
    expect(sitemapRes.status()).toBe(200);
    expect(sitemapRes.headers()["content-type"]).toContain("xml");
    const sitemapXml = await sitemapRes.text();
    expect(sitemapXml.startsWith('<?xml version="1.0" encoding="UTF-8"?>')).toBe(true);
    expect(sitemapXml).not.toContain("404.html");
    expect(sitemapXml).not.toContain(`<loc>${origin}/or/safety-lease/</loc>`);
    expect(sitemapXml).not.toContain(`<loc>${origin}/medicaid/</loc>`);
    expect(sitemapXml).not.toContain(`<loc>${origin}/start/</loc>`);

    // 3. /assets/og-card.png: 200 image/png, PNG magic bytes, 1200x630 <= 25 KB, CORP cross-origin
    const ogRes = await request.get("/assets/og-card.png");
    expect(ogRes.status()).toBe(200);
    expect(ogRes.headers()["content-type"]).toContain("image/png");
    expect(ogRes.headers()["cross-origin-resource-policy"]).toBe("cross-origin");
    expect(ogRes.headers()["cache-control"]).toBe("public, max-age=86400");
    const ogBuf = await ogRes.body();
    expect(ogBuf.length).toBeLessThanOrEqual(25 * 1024);
    expect(
      ogBuf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))
    ).toBe(true);
    expect(ogBuf.readUInt32BE(16)).toBe(1200);
    expect(ogBuf.readUInt32BE(20)).toBe(630);

    const distHeaders = fs.readFileSync(path.resolve(process.cwd(), "dist/_headers"), "utf8");
    expect(distHeaders).toMatch(
      /^\/assets\/og-card\.png\r?\n(?:[ \t]+[^\n]*\r?\n)*?[ \t]+![ \t]*Cross-Origin-Resource-Policy\r?\n(?:[ \t]+[^\n]*\r?\n)*?[ \t]+Cross-Origin-Resource-Policy:[ \t]*cross-origin/m
    );

    // Track browser console errors, pageerrors, CSP violations, and any accidental og-card.png fetches
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    const ogCardRequests: string[] = [];
    page.on("console", (msg) => {
      if (msg.type() === "error") consoleErrors.push(msg.text());
    });
    page.on("pageerror", (err) => pageErrors.push(err.message));
    page.on("request", (req) => {
      if (req.url().includes("og-card.png")) ogCardRequests.push(req.url());
    });

    await page.addInitScript(() => {
      (window as unknown as { __cspViolations: string[] }).__cspViolations = [];
      document.addEventListener("securitypolicyviolation", (e) => {
        (window as unknown as { __cspViolations: string[] }).__cspViolations.push(
          `${e.violatedDirective}:${e.blockedURI}`
        );
      });
    });

    // Parse sitemap XML via browser DOMParser and verify every manifest route is listed
    await page.goto("/", { waitUntil: "networkidle" });
    const parsedSitemap = await page.evaluate((xmlText) => {
      const doc = new DOMParser().parseFromString(xmlText, "application/xml");
      const parseError = doc.querySelector("parsererror")?.textContent ?? null;
      const locs = Array.from(doc.querySelectorAll("url > loc")).map((el) => el.textContent ?? "");
      const lastmods = Array.from(doc.querySelectorAll("url > lastmod")).map(
        (el) => el.textContent ?? ""
      );
      return { parseError, locs, lastmods };
    }, sitemapXml);
    expect(parsedSitemap.parseError).toBeNull();
    expect(parsedSitemap.locs.length).toBe(manifest.routes.length);
    for (const route of manifest.routes) {
      expect(parsedSitemap.locs).toContain(`${origin}${route}`);
    }
    for (const lm of parsedSitemap.lastmods) {
      expect(lm).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    }

    // 4. Verify canonical, OpenGraph, Twitter, and scoped JSON-LD across standard, safety_sensitive, and 404 routes
    const checkRoutes = [
      "/",
      "/open/",
      "/or/renters/",
      "/or/safety-options/",
      "/or/id-records/",
      "/or/bridges/",
      "/about/",
      "/or/helpers/flyer/",
      "/404.html",
    ];
    for (const route of checkRoutes) {
      await page.goto(route, { waitUntil: "networkidle" });
      const cspViolations = await page.evaluate(
        () => (window as unknown as { __cspViolations?: string[] }).__cspViolations ?? []
      );
      expect(cspViolations, `${route} CSP violations`).toEqual([]);

      const metaSnapshot = await page.evaluate(() => {
        const getMeta = (selector: string) =>
          document.querySelector(selector)?.getAttribute("content") ?? null;
        const ldBlocks = Array.from(
          document.querySelectorAll('script[type="application/ld+json"]')
        ).map((el) => el.textContent ?? "");
        return {
          title: document.title,
          description: getMeta('meta[name="description"]'),
          canonical: document.querySelector('link[rel="canonical"]')?.getAttribute("href") ?? null,
          ogUrl: getMeta('meta[property="og:url"]'),
          ogSiteName: getMeta('meta[property="og:site_name"]'),
          ogType: getMeta('meta[property="og:type"]'),
          ogTitle: getMeta('meta[property="og:title"]'),
          ogDescription: getMeta('meta[property="og:description"]'),
          ogImage: getMeta('meta[property="og:image"]'),
          ogImageWidth: getMeta('meta[property="og:image:width"]'),
          ogImageHeight: getMeta('meta[property="og:image:height"]'),
          ogImageAlt: getMeta('meta[property="og:image:alt"]'),
          twitterCard: getMeta('meta[name="twitter:card"]'),
          ldBlocks,
        };
      });

      expect(metaSnapshot.ogSiteName).toBe("CivicDesk");
      expect(metaSnapshot.ogType).toBe("website");
      expect(metaSnapshot.ogTitle).toBe(metaSnapshot.title);
      expect(metaSnapshot.ogDescription).toBe(metaSnapshot.description);
      expect(metaSnapshot.ogImage).toBe(`${origin}/assets/og-card.png`);
      expect(metaSnapshot.ogImageWidth).toBe("1200");
      expect(metaSnapshot.ogImageHeight).toBe("630");
      expect(metaSnapshot.ogImageAlt).toBe(
        "CivicDesk: Free, plain-language Oregon legal steps, deadlines, and benefit bridges."
      );
      expect(metaSnapshot.twitterCard).toBe("summary_large_image");

      if (route === "/404.html") {
        expect(metaSnapshot.canonical).toBeNull();
        expect(metaSnapshot.ogUrl).toBeNull();
      } else {
        expect(metaSnapshot.canonical).toBe(`${origin}${route}`);
        expect(metaSnapshot.ogUrl).toBe(`${origin}${route}`);
      }

      if (route === "/") {
        expect(metaSnapshot.ldBlocks).toHaveLength(1);
        const ld = JSON.parse(metaSnapshot.ldBlocks[0]) as Record<string, unknown>;
        expect(ld["@context"]).toBe("https://schema.org");
        expect(ld["@type"]).toBe("WebSite");
        expect(ld["name"]).toBe("CivicDesk");
        expect(ld["url"]).toBe(`${origin}/`);
        expect(ld["isAccessibleForFree"]).toBe(true);
        expect(ld["license"]).toBe("https://creativecommons.org/licenses/by/4.0/");
      } else if (route === "/open/") {
        expect(metaSnapshot.ldBlocks).toHaveLength(1);
        const ld = JSON.parse(metaSnapshot.ldBlocks[0]) as Record<string, unknown>;
        expect(ld["@context"]).toBe("https://schema.org");
        expect(ld["@type"]).toBe("Dataset");
        expect(ld["name"]).toBe("CivicDesk Open Civic Rules & Conformance Registry");
        expect(ld["url"]).toBe(`${origin}/open/`);
        expect(ld["isAccessibleForFree"]).toBe(true);
        expect(ld["license"]).toBe("https://creativecommons.org/licenses/by/4.0/");
        const dist = ld["distribution"] as Record<string, unknown>;
        expect(dist["@type"]).toBe("DataDownload");
        expect(dist["contentUrl"]).toBe(`${origin}/v1/index.json`);
        expect(dist["encodingFormat"]).toBe("application/json");
      } else {
        expect(metaSnapshot.ldBlocks).toHaveLength(0);
      }
    }

    expect(ogCardRequests).toEqual([]);
    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test("PR 2.5B Oregon workflows: 7-day Expedited SNAP, split eviction notices, SB 1523/HB 4123, Portland 10%+ relocation, SAPO/EPPDAPA/ACP, Form OHA 2673 & homeless ID waivers", async ({
    page,
    request,
  }) => {
    const legacyEvic = await request.get("/or/renters/eviction_notice/yes/", {
      maxRedirects: 0,
    });
    expect(legacyEvic.status()).toBe(301);
    expect(legacyEvic.headers()["location"]).toContain(
      "/or/renters/eviction_notice/nonpayment/yes/"
    );

    await page.goto("/or/benefits/urgent_snap/", { waitUntil: "networkidle" });
    await expect(page.locator("[data-cd-deadline-cell]").first()).toHaveText(
      "Emergency SNAP: 7 days"
    );
    await expect(page.locator(".cd-steps")).toContainText(/county SNAP work rules/i);

    await page.goto("/or/renters/eviction_notice/for_cause_30d/", { waitUntil: "networkidle" });
    await expect(page.locator('[data-cd-days-radio][value="30"]')).toHaveCount(1);
    await page.goto("/or/renters/eviction_notice/no_cause_90d/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-steps")).toContainText(/Portland or Eugene/i);
    await page.goto("/or/renters/eviction_notice/illegal_lockout/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-steps")).toContainText(/HB 4123/i);
    await page.goto("/or/renters/rent_increase/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-steps")).toContainText(/Portland 10\.0%\+ raise/i);

    await page.goto("/or/safety-options/", { waitUntil: "networkidle" });
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "Other protection order" }).click();
    await expect(page.locator('[data-cd-branch-item="3"]')).toContainText(/EPPDAPA/i);
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "Hide home address" }).click();
    await expect(page.locator('[data-cd-branch-item="4"]')).toContainText(/Address Confidentiality Program/i);

    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "Oregon birth record" }).click();
    await expect(page.locator('[data-cd-branch-item="3"]')).toContainText(/Form OHA 2673/i);
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "Free ID (unhoused)" }).click();
    await expect(page.locator('[data-cd-branch-item="4"]')).toContainText(/ORS 432\.450/i);
  });

  test("PR 3A multi-state calendar engine, neutral safety .ics filename & date-input wipe", async ({
    page,
  }) => {
    // 1. Safety-sensitive route uses neutral reminder-YYYYMMDD.ics filename & clears date input on Wipe
    await page.goto("/or/safety-options/", { waitUntil: "networkidle" });
    const safetyClockDate = page.locator('[data-cd-branch-item="0"] [data-cd-date-input]').first();
    await safetyClockDate.fill("2026-12-04");
    const safetyIcsBtn = page.locator('[data-cd-branch-item="0"] [data-cd-ics-btn]').first();
    const safetyDlPromise = page.waitForEvent("download");
    await safetyIcsBtn.click();
    const safetyDl = await safetyDlPromise;
    const dlAttr = safetyDl.suggestedFilename();
    expect(dlAttr).toMatch(/^reminder-\d{8}\.ics$/);
    expect(dlAttr).not.toMatch(/protective|safety|fapa/i);

    // Switch to End lease early (which has PacketPrepSection + Wipe button)
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "End lease early" }).click();
    const branch1 = page.locator('[data-cd-branch-item="1"]');
    const leaseDateInput = branch1.locator("[data-cd-date-input]").first();
    await leaseDateInput.fill("2026-12-04");
    const leasePkt = branch1.locator('[data-cd-packet="true"]').first();
    await leasePkt.locator("summary").click();
    await leasePkt.locator('[data-cd-wipe-vault="true"]').click();
    await expect(leaseDateInput).toHaveValue("");

    // 2. Client-side JS statutory calendar honors data-cd-jurisdiction for WA (RCW 1.16.050) & UT (§ 63G-1-301)
    await page.goto("/or/family/served_papers/yes/", { waitUntil: "networkidle" });
    const clockCard = page.locator(".cd-clock-box").first();
    const dateInput = clockCard.locator("[data-cd-date-input]");

    // Set jurisdiction to us-ut: +30d from 2026-06-24 = Fri Jul 24, 2026 (Pioneer Day) -> rolls to Mon Jul 27, 2026
    await dateInput.evaluate((el) => el.setAttribute("data-cd-jurisdiction", "us-ut"));
    await dateInput.fill("2026-06-24");
    await expect(clockCard.locator("[data-cd-deadline-cell]")).toContainText("Mon, Jul 27, 2026");

    // Set jurisdiction to us-or for same start date: Fri Jul 24, 2026 is NOT an Oregon holiday -> stays Fri Jul 24, 2026
    await dateInput.evaluate((el) => el.setAttribute("data-cd-jurisdiction", "us-or"));
    await dateInput.dispatchEvent("input");
    await expect(clockCard.locator("[data-cd-deadline-cell]")).toContainText("Fri, Jul 24, 2026");

    // Set jurisdiction to us-wa: +30d from 2026-10-28 = Fri Nov 27, 2026 (Native American Heritage Day) -> rolls to Mon Nov 30, 2026
    await dateInput.evaluate((el) => el.setAttribute("data-cd-jurisdiction", "us-wa"));
    await dateInput.fill("2026-10-28");
    await expect(clockCard.locator("[data-cd-deadline-cell]")).toContainText("Mon, Nov 30, 2026");
  });

  test("PR 3B multi-state E2E: <35w State Front Door (/), WA HB 1217 & Right to Counsel, UT 3-business-day clock, MT build stamp & 5-day deposit notice", async ({
    page,
  }) => {
    // 1. Root / is <35-word StateFrontDoorPage linking to /or/, /wa/, /ut/
    await page.goto("/", { waitUntil: "networkidle" });
    await expect(page.locator("h1")).toHaveText("Pick your state.");
    await expect(page.locator('main a[href="/or/"]')).toBeVisible();
    await expect(page.locator('main a[href="/wa/"]')).toBeVisible();
    await expect(page.locator('main a[href="/ut/"]')).toBeVisible();

    // 2. Washington: HB 1217 rent cap, Right to Counsel, localized Washington Law Help footer, and RCW 59.18.575 lease-release form
    await page.goto("/wa/renters/rent_increase/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-steps")).toContainText(/9\.683%/);
    await expect(page.locator(".cd-pass-help").first()).toContainText("Washington LawHelp");

    await page.goto("/wa/bridges/", { waitUntil: "networkidle" });
    await expect(page.locator("#wa-gr34-fee-waiver")).toBeVisible();
    await expect(page.locator("#wa-rtc-eviction-counsel")).toBeVisible();
    await expect(page.locator("#or-court-fee-waiver")).toHaveCount(0);

    await page.goto("/wa/safety-options/", { waitUntil: "networkidle" });
    await page.locator('.cd-seg-btn[role="radio"]', { hasText: "End lease early" }).click();
    const waLeasePkt = page.locator('[data-cd-branch-item="1"] [data-cd-packet="true"]');
    await waLeasePkt.locator("summary").click();
    await expect(waLeasePkt.locator('[data-cd-form-heading="true"]')).toHaveText(
      "Survivor Early Lease Release Notice (RCW 59.18.575)"
    );

    // 3. Utah: Mountain Time (MT) build stamp, 3-business-day summons clock skipping weekends & Pioneer Day, and § 57-17-5 deposit notice
    await page.goto("/ut/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-build-stamp")).toContainText("MT");

    await page.goto("/ut/renters/eviction_court/yes/", { waitUntil: "networkidle" });
    await expect(page.locator(".cd-pass-help").first()).toContainText("Utah Legal Services");
    const utDate = page.locator("[data-cd-date-input]").first();
    // Thu, Jul 23, 2026 + 3 business days (Fri Jul 24 = Pioneer Day in UT, Sat/Sun skipped -> Mon Jul 27, Tue Jul 28, Wed Jul 29)
    await utDate.fill("2026-07-23");
    await expect(page.locator("[data-cd-deadline-cell]").first()).toHaveText("Wed, Jul 29, 2026");

    await page.goto("/ut/renters/deposit/yes/", { waitUntil: "networkidle" });
    const utPkt = page.locator('[data-cd-packet="true"]');
    await utPkt.locator("summary").click();
    await expect(utPkt.locator('[data-cd-form-heading="true"]')).toHaveText(
      "Tenant 5-Business-Day Notice to Provide Deposit Disposition (Utah Code §§ 57-17-3, 57-17-5)"
    );
  });

  test("PR 3C E2E: static /v1/attestations/ ES256 verification, /about/rebuild/ note, legacy 301s, camera=() lock & bilingual cover slips", async ({
    page,
    request,
  }) => {
    // 1. Static /v1/attestations/ endpoints + cryptographic ES256 signature & RFC 9901 SHA-256 verification
    const attIdxRes = await request.get("/v1/attestations/index.json");
    expect(attIdxRes.status()).toBe(200);
    expect(attIdxRes.headers()["permissions-policy"]).toContain("camera=()");
    const attIdx = await attIdxRes.json();
    expect(attIdx.hosting_model.runtime_compute).toBe("none");
    expect(attIdx.hosting_model.camera_ui).toBe("none");

    const jwks = await (await request.get("/v1/attestations/jwks-example.json")).json();
    const vectorsDoc = await (await request.get("/v1/attestations/test-vectors.json")).json();
    const tv1 = vectorsDoc.vectors[0];
    const [issuerJwt, discB64, kbJwt] = tv1.compact_sd_jwt_presentation.split("~");
    const issuerJwk = jwks.keys.find((k: { kid: string }) => k.kid === tv1.issuer_kid);
    const holderJwk = jwks.keys.find((k: { kid: string }) => k.kid === tv1.holder_kid);
    const [ih, ip, isig] = issuerJwt.split(".");
    expect(
      crypto.verify(
        "sha256",
        Buffer.from(`${ih}.${ip}`, "utf8"),
        { key: crypto.createPublicKey({ key: issuerJwk, format: "jwk" }), dsaEncoding: "ieee-p1363" },
        Buffer.from(isig, "base64url")
      )
    ).toBe(true);
    const [kh, kp, ksig] = kbJwt.split(".");
    expect(
      crypto.verify(
        "sha256",
        Buffer.from(`${kh}.${kp}`, "utf8"),
        { key: crypto.createPublicKey({ key: holderJwk, format: "jwk" }), dsaEncoding: "ieee-p1363" },
        Buffer.from(ksig, "base64url")
      )
    ).toBe(true);
    const discDigest = crypto.createHash("sha256").update(discB64, "utf8").digest("base64url");
    const decodedIssuerPayload = JSON.parse(Buffer.from(ip, "base64url").toString("utf8"));
    expect(decodedIssuerPayload._sd).toContain(discDigest);

    // 2. /about/ -> /about/rebuild/ transparency note & public changelog
    await page.goto("/about/", { waitUntil: "networkidle" });
    await page.locator('a[href="/about/rebuild/"]').click();
    await expect(page).toHaveURL(/\/about\/rebuild\/$/);
    await expect(page.locator("h1")).toHaveText("Why CivicDesk rebuilt from scratch");
    await expect(page.locator("#changelog")).toContainText("Phase 3C");

    // 3. Legacy civicdesk.net 301 redirects (/medicaid/*, /id-records/*, /changelog, /v1/attestations)
    for (const [fromPath, expectedLocation] of [
      ["/medicaid/renewal/", "/or/benefits/"],
      ["/id-records/court/", "/or/id-records/"],
      ["/changelog", "/about/rebuild/"],
      ["/v1/attestations", "/v1/attestations/index.json"],
    ] as const) {
      const r = await request.get(fromPath, { maxRedirects: 0 });
      expect(r.status(), `${fromPath} status`).toBe(301);
      expect(r.headers()["location"], `${fromPath} location`).toBe(expectedLocation);
    }

    // 4. Bilingual (English / Español) printable legal cover slip toggle (hidden when OFF, visible when ON, preserves <span lang="es">, zero storage)
    await page.goto("/or/family/served_papers/yes/", { waitUntil: "networkidle" });
    await page.getByText(/Printable legal cover slip/i).click();
    const bilingualBtn = page.locator("[data-cd-slip-bilingual]");
    await expect(bilingualBtn).toHaveAttribute("aria-pressed", "false");
    await expect(bilingualBtn.locator('span[lang="es"]')).toHaveText("Español");
    const slipEs = page.locator(".cd-cover-slip .cd-slip-es");
    await expect(slipEs).toBeHidden();
    await bilingualBtn.click();
    await expect(bilingualBtn).toHaveAttribute("aria-pressed", "true");
    const slipBodyPs = page.locator(".cd-cover-slip p:not(.cd-slip-heading):not(.cd-slip-blanks)");
    await expect(slipBodyPs).toHaveCount(2);
    await expect(slipEs).toBeVisible();
    await expect(slipEs).toHaveAttribute("lang", "es");
    await expect(slipEs).toContainText("Español (resumen): Presento este aviso o solicitud por escrito conforme a");
    await expect(slipEs).not.toContainText("apelación o audiencia");
    await expect(slipBodyPs.first()).toContainText("English:");
    await expect(page.locator(".cd-slip-heading")).toContainText(
      "Hoja de presentación legal bilingüe / Bilingual legal cover slip:"
    );
    await expect(page.locator(".cd-slip-blanks")).toContainText(
      "N.º de caso o ID / Case or ID #:"
    );
    await bilingualBtn.click();
    await expect(bilingualBtn).toHaveAttribute("aria-pressed", "false");
    await expect(slipEs).toBeHidden();
    await expect(slipEs).toHaveAttribute("lang", "es");

    // 5. Passport stay guard on /or/id-records/ never tells Spanish readers to submit under EO 14168
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    const idCoverDetails = page.locator(".cd-branch-details[open] [data-cd-cover-details]");
    await idCoverDetails.locator("summary").click();
    await idCoverDetails.locator("[data-cd-slip-bilingual]").click();
    const idSlipEs = idCoverDetails.locator(".cd-slip-es");
    await expect(idSlipEs).toBeVisible();
    await expect(idSlipEs).toContainText(
      "Aviso sobre pasaportes: No envíe por correo un pasaporte vigente con marcador de sexo actualizado o marcador X; los pasaportes existentes siguen siendo válidos hasta su vencimiento."
    );
    await expect(idSlipEs).not.toContainText("conforme a EO 14168");
  });

  test("Utah /ut/id-records/ multi-value show_if preserves has_benefit_letter on Sex designation order and reaches $375 fee-waiver pass", async ({
    page,
  }) => {
    await page.goto("/ut/id-records/", { waitUntil: "networkidle" });
    const startUrl = page.url();
    const startHistory = await page.evaluate(() => window.history.length);

    const primaryGroup = page
      .locator('.cd-seg-track[role="radiogroup"]')
      .first();
    const primaryRadios = primaryGroup.locator(
      'button.cd-seg-btn[role="radio"]'
    );
    await expect(primaryRadios).toHaveCount(3);
    await expect(primaryRadios.nth(0)).toHaveText("Legal name change");
    await expect(primaryRadios.nth(1)).toHaveText("Sex designation order");
    await expect(primaryRadios.nth(2)).toHaveText("Free homeless ID");

    const letterControls = page.locator('[data-seg-controls="has_benefit_letter"]');
    const letterHiddenNote = page.locator('[data-seg-hidden-note="has_benefit_letter"]');
    await expect(letterControls).toBeVisible();
    await expect(letterControls).toContainText("$375 District Court filing fee");
    await expect(letterHiddenNote).toBeHidden();

    // Selecting Sex designation order keeps has_benefit_letter visible and shows the $375 waiver pass
    await primaryRadios.nth(1).click();
    await expect(primaryRadios.nth(1)).toHaveAttribute("aria-checked", "true");
    await expect(letterControls).toBeVisible();
    await expect(letterHiddenNote).toBeHidden();

    const sexYesPass = page.locator('[data-cd-branch-item="2"]');
    const sexNoPass = page.locator('[data-cd-branch-item="3"]');
    await expect(sexYesPass).toBeVisible();
    await expect(sexYesPass).toContainText("Attach Motion to Waive Fees + benefit letter");
    await expect(sexYesPass).toContainText("$0 if waived");

    // Toggling to No benefit letter shows the <=150% FPL $375 waiver pass
    await letterControls
      .locator('button.cd-seg-btn[role="radio"]', { hasText: "No benefit letter" })
      .click();
    await expect(sexNoPass).toBeVisible();
    await expect(sexNoPass).toContainText("Submit Motion to Waive Fees if <=150% FPL");
    await expect(sexNoPass).toContainText("$375 (waivable)");

    // Toggling back to Have benefit letter returns to the $0-if-waived pass
    await letterControls
      .locator('button.cd-seg-btn[role="radio"]', { hasText: "Have benefit letter" })
      .click();
    await expect(sexYesPass).toBeVisible();

    // Selecting Free homeless ID hides has_benefit_letter controls and reveals hidden_note
    await primaryRadios.nth(2).click();
    await expect(letterControls).toBeHidden();
    await expect(letterHiddenNote).toBeVisible();
    await expect(letterHiddenNote).toContainText(/Unhoused Utah ID/i);

    expect(page.url()).toBe(startUrl);
    expect(await page.evaluate(() => window.history.length)).toBe(startHistory);
  });
});




