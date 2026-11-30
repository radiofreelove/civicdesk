import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";

const CORE_ROUTES = [
  "/",
  "/or/benefits/",
  "/or/benefits/renewal/no/",
  "/or/benefits/unlock/yes/",
  "/or/renters/",
  "/or/renters/eviction_notice/yes/",
  "/or/renters/subsidized_aid/yes/",
  "/or/safety-lease/",
  "/or/id-records/",
  "/bridges/",
  "/open/",
  "/about/",
];

const SAFETY_ROUTES = new Set(["/or/safety-lease/", "/or/id-records/"]);

test.describe("WCAG 2.2 AA + AAA Contrast, Reflow, Targets, Privacy & No-JS Gates", () => {
  for (const route of CORE_ROUTES) {
    test(`axe-core WCAG 2.2 AA + AAA 7:1 contrast & privacy: ${route}`, async ({
      page,
      context,
    }) => {
      const thirdPartyRequests: string[] = [];
      page.on("request", (req) => {
        const url = req.url();
        if (!url.startsWith("http://127.0.0.1:4173") && !url.startsWith("data:") && !url.startsWith("blob:")) {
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

      // Contextual Quick Exit scoping check
      const exitCount = await page.locator('[data-cd-exit="true"]').count();
      expect(exitCount).toBe(SAFETY_ROUTES.has(route) ? 1 : 0);

      // Axe WCAG 2.2 AA + AAA enhanced contrast (>= 7:1)
      const axeResults = await new AxeBuilder({ page })
        .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"])
        .withRules(["color-contrast-enhanced"])
        .analyze();
      expect(
        axeResults.violations,
        JSON.stringify(axeResults.violations, null, 2)
      ).toEqual([]);

      // Touch target floor: >= 44px height for primary controls
      const undersized = await page.evaluate(() => {
        const els = Array.from(
          document.querySelectorAll(
            "a.cd-tile, a.cd-answer-chip, a.cd-official-link, a.cd-unlock-chip, a.cd-exit-btn, a.cd-back-link, button.cd-btn, button.cd-branch-pill, summary, .cd-nav a, .cd-check-label"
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

      // Inject WCAG 1.4.12 text spacing overrides
      await page.addStyleTag({
        content:
          "* { line-height: 1.5 !important; letter-spacing: 0.12em !important; word-spacing: 0.16em !important; } p { margin-bottom: 2em !important; }",
      });
      const overflowSpacing = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth
      );
      expect(overflowSpacing).toBeLessThanOrEqual(0);
    });
  }

  test("forced-colors & reduced-motion preserve visible boundaries", async ({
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
  });

  test("complete renter triage flow with JavaScript disabled", async ({
    browser,
  }) => {
    const context = await browser.newContext({ javaScriptEnabled: false });
    const page = await context.newPage();

    await page.goto("/");
    await page.getByRole("link", { name: /Renters & Housing/i }).click();
    await expect(page).toHaveURL(/\/or\/renters\/$/);

    await page.getByRole("link", { name: /Unpaid rent notice/i }).click();
    await page.getByRole("link", { name: /Yes, have letter/i }).click();

    await expect(page).toHaveURL(/\/or\/renters\/eviction_notice\/yes\/$/);
    await expect(page.getByText(/Written rule/i)).toBeVisible();
    await expect(page.getByText(/\$0 court waiver/i)).toBeVisible();

    // Expand native <details> legal proof drawer with zero JS
    await page.getByText(/Law, dates & official links/i).click();
    await expect(page.locator("strong", { hasText: /ORS 90\.394/i })).toBeVisible();

    await context.close();
  });

  test("keyboard-only navigation works with zero focus occlusion", async ({
    page,
  }) => {
    await page.goto("/or/benefits/");
    await page.keyboard.press("Tab"); // Skip link
    await page.keyboard.press("Tab"); // Brand
    for (let i = 0; i < 6; i++) {
      await page.keyboard.press("Tab");
      const occluded = await page.evaluate(() => {
        const el = document.activeElement;
        if (!el) return true;
        const r = el.getBoundingClientRect();
        return r.top < 0 || r.bottom > window.innerHeight;
      });
      expect(occluded).toBe(false);
    }
  });

  test("local bridge filter highlights checked pills and resets cleanly", async ({ page }) => {
    await page.goto("/bridges/", { waitUntil: "networkidle" });
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText("Reuse 1 letter");
    const resetBtn = page.locator("[data-cd-filter-reset]");
    await expect(resetBtn).toBeHidden();

    await page.getByLabel(/LIHEAP/i).check();
    await expect(page.locator("#cd-bridge-status")).toContainText("1 legal bridge");
    await expect(page.locator(".cd-check-label.is-checked")).toHaveCount(1);
    await expect(resetBtn).toBeVisible();
    await expect(page.locator("#fed-renter-weatherization")).toBeVisible();
    await expect(page.locator("#fed-wic-adjunct")).toBeHidden();

    await resetBtn.click();
    await expect(page.locator("#cd-bridge-status")).toContainText("Showing all 7 legal bridges.");
    await expect(page.locator(".cd-check-label.is-checked")).toHaveCount(0);
    await expect(resetBtn).toBeHidden();
    await expect(page.locator("#fed-wic-adjunct")).toBeVisible();
  });

  test("about stacked cards have vertical gaps and active nav state", async ({ page }) => {
    await page.goto("/about/", { waitUntil: "networkidle" });
    await expect(page.locator('.cd-nav a[aria-current="page"]')).toHaveText("About");
    const gaps = await page.evaluate(() => {
      const cards = Array.from(document.querySelectorAll(".cd-card"));
      const out: number[] = [];
      for (let i = 1; i < cards.length; i++) {
        out.push(cards[i].getBoundingClientRect().top - cards[i - 1].getBoundingClientRect().bottom);
      }
      return out;
    });
    expect(gaps.length).toBeGreaterThanOrEqual(2);
    for (const g of gaps) expect(g).toBeGreaterThanOrEqual(14);
  });

  test("safe .ics calculator prompts on blank date, previews live deadline, and groups OR proofs", async ({
    page,
  }) => {
    await page.goto("/or/safety-lease/", { waitUntil: "networkidle" });

    // Universal back link on single-step topic page
    await expect(page.locator(".cd-back-link")).toContainText("All Oregon topics");

    // Grouped OR proof keeps Protective order & Advocate/police statement paired
    const group = page.locator(".cd-proof-choice-group").first();
    await expect(group).toContainText("Protective order");
    await expect(group).toContainText("Advocate or police statement");

    // Explicit disclosure chevron on accordions
    expect(await page.locator(".cd-details > summary .cd-chevron").count()).toBeGreaterThanOrEqual(2);

    // Blank date click warns instead of downloading silently
    const preview = page.locator("[data-cd-deadline-preview]").first();
    await page.locator("[data-cd-ics-btn]").first().click();
    await expect(preview).toContainText(/Enter the start date first/i);

    // Explicit date shows exact calculated deadline (Dec 1 + 14 days = Dec 15, 2026)
    await page.locator("[data-cd-date-input]").first().fill("2026-12-01");
    await expect(preview).toContainText("Tuesday, December 15, 2026");

    // Use today helper populates input
    await page.locator("[data-cd-use-today]").first().click();
    await expect(preview).toContainText("Calculated deadline:");

    // beforeprint auto-opens closed cover slip and afterprint restores it
    const coverDet = page.locator("[data-cd-cover-details]").first();
    expect(await coverDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);
    await page.evaluate(() => window.dispatchEvent(new Event("beforeprint")));
    expect(await coverDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(true);
    await page.evaluate(() => window.dispatchEvent(new Event("afterprint")));
    expect(await coverDet.evaluate((el: HTMLDetailsElement) => el.open)).toBe(false);
  });

  test("single-URL /or/id-records/ switches paths in RAM without URL leakage or bogus DMV suffix", async ({
    page,
  }) => {
    await page.goto("/or/id-records/", { waitUntil: "networkidle" });
    const startUrl = page.url();

    const pills = page.locator(".cd-branch-pill");
    await expect(pills).toHaveCount(3);
    const dmvPill = pills.filter({ hasText: "Update Oregon DMV ID" });
    await expect(dmvPill).toHaveCount(1);
    await expect(dmvPill).not.toContainText(/benefit letter/i);

    await dmvPill.click();
    await expect(dmvPill).toHaveAttribute("aria-pressed", "true");
    expect(page.url()).toBe(startUrl);
    await expect(page.getByText(/OAR 735-062-0014|Oregon DMV/i).first()).toBeVisible();
  });
});
