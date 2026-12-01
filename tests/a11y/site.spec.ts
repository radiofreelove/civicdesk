import fs from "node:fs";
import path from "node:path";
import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";

interface IndexManifest {
  assets: {
    css: string;
    js: string;
    favicon: string;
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
            "a.cd-tile, a.cd-answer-chip, a.cd-official-link, a.cd-unlock-chip, a.cd-exit-btn, a.cd-back-link, a.cd-filter-pill, a.cd-support-link, button.cd-btn, button.cd-branch-pill, summary, .cd-nav a"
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
    }

    const cssRes = await request.get(manifest.assets.css);
    expect(cssRes.status()).toBe(200);
    expect(cssRes.headers()["cache-control"]).toBe(
      "public, max-age=31536000, immutable"
    );

    const legacySafety = await request.get("/or/safety-lease/", {
      maxRedirects: 0,
    });
    expect(legacySafety.status()).toBe(301);
    expect(legacySafety.headers()["location"]).toBe("/or/lease-options/");

    const legacyRenewal = await request.get("/or/benefits/renewal/no/", {
      maxRedirects: 0,
    });
    expect(legacyRenewal.status()).toBe(301);
    expect(legacyRenewal.headers()["location"]).toBe(
      "/or/benefits/renewal/expansion_19_64/"
    );
  });

  test("forced-colors & reduced-motion preserve distinct solid/dashed/double/dotted authority borders", async ({
    page,
  }) => {
    await page.emulateMedia({
      forcedColors: "active",
      reducedMotion: "reduce",
    });

    await page.goto("/or/renters/eviction_notice/yes/", {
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
    const localStyle = await page
      .locator(".cd-auth-local_varies")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);
    const judgeStyle = await page
      .locator(".cd-auth-judgment_bound")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);

    expect(ruleStyle).toBe("solid");
    expect(localStyle).toBe("dotted");
    expect(judgeStyle).toBe("dashed");

    await page.goto("/or/benefits/renewal/expansion_19_64/", {
      waitUntil: "networkidle",
    });
    const courtStyle = await page
      .locator(".cd-auth-in_court")
      .first()
      .evaluate((el) => getComputedStyle(el).borderTopStyle);
    expect(courtStyle).toBe("double");
  });

  test("complete renter triage and static bridge filter flows with JavaScript disabled", async ({
    browser,
  }) => {
    const context = await browser.newContext({ javaScriptEnabled: false });
    const page = await context.newPage();

    // 1. Renter triage flow with benefit letter
    await page.goto("/");
    await page.getByRole("link", { name: /Renters & Housing/i }).click();
    await expect(page).toHaveURL(/\/or\/renters\/$/);

    await page.getByRole("link", { name: /Unpaid rent notice/i }).click();
    await page.getByRole("link", { name: /Yes, have letter/i }).click();

    await expect(page).toHaveURL(/\/or\/renters\/eviction_notice\/yes\/$/);
    await expect(page.getByText(/Written rule/i).first()).toBeVisible();
    await expect(page.getByText(/Court\/agency decides/i).first()).toBeVisible();
    await expect(page.getByText(/\$88 \(ask to waive\)/i)).toBeVisible();
    await expect(page.locator(".cd-unlock-chip")).toContainText(/Ask to waive fees/i);

    // Expand native <details> legal proof drawer with zero JS
    await page.getByText(/Law, dates & official links/i).click();
    await expect(
      page.locator("strong", { hasText: /ORS 90\.394\(2\)/i })
    ).toBeVisible();

    // Negative unlock check: no-letter route must not show active unlock chip
    await page.goto("/or/renters/eviction_notice/no/");
    await expect(page.locator(".cd-unlock-chip")).toHaveCount(0);

    // 2. Pre-rendered static /bridges/<proof>/ routes work 100% without JS
    await page.goto("/bridges/");
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText(
      "Reuse one benefit letter"
    );
    await expect(page.locator("#cd-bridge-status")).toContainText(
      "Showing all 7 legal bridges."
    );

    await page.getByRole("link", { name: /LIHEAP \(heat\)/i }).click();
    await expect(page).toHaveURL(/\/bridges\/liheap\/$/);
    await expect(page.locator("#cd-bridge-status")).toContainText(
      "LIHEAP (heat) unlocks 1 legal bridge."
    );
    await expect(page.locator("#fed-renter-weatherization")).toBeVisible();
    await expect(page.locator("#fed-wic-adjunct")).toHaveCount(0);

    await page.getByRole("link", { name: /Clear selection/i }).click();
    await expect(page).toHaveURL(/\/bridges\/$/);
    await expect(page.locator("#cd-bridge-status")).toContainText(
      "Showing all 7 legal bridges."
    );

    await page.getByRole("link", { name: /Medicare Savings \(MSP\)/i }).click();
    await expect(page).toHaveURL(/\/bridges\/msp\/$/);
    await expect(page.locator("#fed-msp-part-d-lis")).toBeVisible();

    await context.close();
  });

  test("keyboard-only navigation works with zero focus occlusion including sticky Quick Exit pages", async ({
    page,
  }) => {
    for (const url of ["/or/benefits/", "/or/lease-options/"]) {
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

    await page.goto("/or/lease-options/", { waitUntil: "networkidle" });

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
    expect(page.url()).toContain("/or/lease-options/");

    await page.keyboard.press("Shift");
    await page.keyboard.press("Shift");
    await page.keyboard.press("a");
    await page.keyboard.press("Shift");
    expect(page.url()).toContain("/or/lease-options/");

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
    await page.goto("/or/renters/eviction_notice/yes/", {
      waitUntil: "networkidle",
    });

    const preview = page.locator("[data-cd-deadline-preview]").first();
    const input = page.locator("[data-cd-date-input]").first();
    const icsBtn = page.locator("[data-cd-ics-btn]").first();

    // Blank date warns instead of silently downloading
    await icsBtn.click();
    await expect(preview).toContainText(/Enter the start date first/i);

    // Out-of-bounds year warns
    await input.fill("1999-01-01");
    await expect(preview).toContainText(/Check the year/i);

    // Default 10-day calculation (Dec 1 + 10 days = Dec 11, 2026)
    await input.fill("2026-12-01");
    await expect(preview).toContainText("Friday, December 11, 2026 (+10 days");

    // Switch to 13-day (day 5+) and check Mailed (+3d) => +16 days = Dec 17, 2026
    await page.locator("[data-cd-days-select]").first().selectOption("13");
    await page.locator("[data-cd-mail-extra-for]").first().check();
    await expect(preview).toContainText("Thursday, December 17, 2026 (+16 days");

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

  test("single-URL safety pages (/or/id-records/ and /or/lease-options/) use WAI-ARIA tablist in RAM without URL leakage", async ({
    page,
  }) => {
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    const idStartUrl = page.url();

    const tabs = page.locator('.cd-branch-pill[role="tab"]');
    await expect(tabs).toHaveCount(3);
    await expect(tabs.nth(0)).toHaveAttribute("aria-selected", "true");
    await expect(
      page.getByText(/Also update: passport & birth record/i).first()
    ).toBeVisible();
    await expect(page.getByText(/Form SS-5/i).first()).toBeVisible();

    // Keyboard ArrowRight switches tab focus and active panel in RAM
    await tabs.nth(0).focus();
    await page.keyboard.press("ArrowRight");
    await expect(tabs.nth(1)).toHaveAttribute("aria-selected", "true");
    expect(page.url()).toBe(idStartUrl);

    const dmvTab = tabs.filter({ hasText: "DMV sex marker only" });
    await expect(dmvTab).toHaveCount(1);
    await expect(dmvTab).not.toContainText(/benefit letter/i);
    await dmvTab.click();
    await expect(dmvTab).toHaveAttribute("aria-selected", "true");
    expect(page.url()).toBe(idStartUrl);
    await expect(
      page.locator('[data-cd-branch-item="2"] .cd-step-title').first()
    ).toBeVisible();

    // Lease Options: 24/7 confidential hotline, all 4 ORS 90.453 OR proofs, and ORS 90.459 lock change tab
    await page.goto("/or/lease-options/", { waitUntil: "networkidle" });
    const leaseStartUrl = page.url();
    await expect(page.locator(".cd-support-link")).toContainText("1\u2011800\u2011799\u20117233");

    const group = page.locator(".cd-proof-choice-group").first();
    await expect(group).toContainText("Protective order");
    await expect(group).toContainText("Police report");
    await expect(group).toContainText("Conviction record");
    await expect(group).toContainText("Free advocate statement");

    const lockTab = page
      .locator('.cd-branch-pill[role="tab"]')
      .filter({ hasText: "Stay and change locks" });
    await lockTab.click();
    await expect(lockTab).toHaveAttribute("aria-selected", "true");
    expect(page.url()).toBe(leaseStartUrl);
    await expect(
      page.getByText(/Ask your landlord in writing for a prompt lock change/i)
    ).toBeVisible();
  });
});
