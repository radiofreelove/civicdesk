export const CLIENT_JS = `/* CivicDesk Progressive Enhancement — Zero Cookies, Zero Analytics, Zero Client Legal Logic */
(function () {
  "use strict";

  // 1. Contextual Quick Exit (strictly on safety_sensitive routes: skip link + sticky bar + triple-Shift)
  var exitLinks = Array.prototype.slice.call(document.querySelectorAll("[data-cd-exit]"));
  if (exitLinks.length > 0) {
    var dest = exitLinks[0].getAttribute("href") || "https://www.weather.gov";
    var triggerExit = function (ev) {
      if (ev) ev.preventDefault();
      document.title = "Weather";
      if (document.body) {
        document.body.textContent = "";
      }
      window.location.replace(dest);
    };
    exitLinks.forEach(function (el) {
      el.addEventListener("click", triggerExit);
    });

    var shiftTimes = [];
    window.addEventListener("keydown", function (ev) {
      if (ev.key !== "Shift") {
        shiftTimes = [];
        return;
      }
      if (ev.repeat) return;
      var now = Date.now();
      shiftTimes = shiftTimes.filter(function (t) { return now - t < 1500; });
      shiftTimes.push(now);
      if (shiftTimes.length >= 3) {
        triggerExit();
      }
    });
  }

  // 2. Local RFC 5545 .ics Calendar Deadline Calculator (escaping, 75-octet folding, holiday-aware, sanity check)
  function formatIcsDate(d) {
    var y = d.getUTCFullYear();
    var m = String(d.getUTCMonth() + 1).padStart(2, "0");
    var day = String(d.getUTCDate()).padStart(2, "0");
    return "" + y + m + day;
  }

  function formatUtcTimestamp(d) {
    return d.toISOString().replace(/[-:]/g, "").replace(/\\.\\d+Z$/, "Z");
  }

  function formatLocalInputDate(d) {
    var y = d.getFullYear();
    var m = String(d.getMonth() + 1).padStart(2, "0");
    var day = String(d.getDate()).padStart(2, "0");
    return y + "-" + m + "-" + day;
  }

  function parseInputDateUtc(val) {
    if (!val) return null;
    var parts = val.split("-");
    if (parts.length !== 3) return null;
    var y = Number(parts[0]);
    var m = Number(parts[1]);
    var day = Number(parts[2]);
    if (!y || !m || !day) return null;
    var dt = new Date(Date.UTC(y, m - 1, day));
    if (dt.getUTCFullYear() !== y || dt.getUTCMonth() !== m - 1 || dt.getUTCDate() !== day) {
      return null;
    }
    return dt;
  }

  function isDateOutOfBounds(baseDate) {
    var now = Date.now();
    var diffDays = (baseDate.getTime() - now) / 86400000;
    return diffDays < -366 || diffDays > 1826;
  }

  function nthWeekdayOfMonthUtc(year, monthZero, weekday, nth) {
    var first = new Date(Date.UTC(year, monthZero, 1));
    var offset = (weekday - first.getUTCDay() + 7) % 7;
    return 1 + offset + (nth - 1) * 7;
  }

  function lastMondayOfMayUtc(year) {
    var last = new Date(Date.UTC(year, 4, 31));
    var offset = (last.getUTCDay() - 1 + 7) % 7;
    return 31 - offset;
  }

  function isCourtOrFederalHolidayUtc(d) {
    var y = d.getUTCFullYear();
    var m = d.getUTCMonth();
    var day = d.getUTCDate();
    if (m === 0 && day === 1) return true; // New Year's Day
    if (m === 0 && day === nthWeekdayOfMonthUtc(y, 0, 1, 3)) return true; // MLK Day
    if (m === 1 && day === nthWeekdayOfMonthUtc(y, 1, 1, 3)) return true; // Presidents' Day
    if (m === 4 && day === lastMondayOfMayUtc(y)) return true; // Memorial Day
    if (m === 5 && day === 19) return true; // Juneteenth
    if (m === 6 && day === 4) return true; // Independence Day
    if (m === 8 && day === nthWeekdayOfMonthUtc(y, 8, 1, 1)) return true; // Labor Day
    if (m === 10 && day === 11) return true; // Veterans Day
    if (m === 10 && day === nthWeekdayOfMonthUtc(y, 10, 4, 4)) return true; // Thanksgiving
    if (m === 11 && day === 25) return true; // Christmas
    return false;
  }

  function addCalendarDays(baseDate, days) {
    var d = new Date(baseDate.getTime());
    d.setUTCDate(d.getUTCDate() + days);
    return d;
  }

  function addWorkingDays(baseDate, days, skipHolidays) {
    var d = new Date(baseDate.getTime());
    var added = 0;
    while (added < days) {
      d.setUTCDate(d.getUTCDate() + 1);
      var wd = d.getUTCDay();
      if (wd === 0 || wd === 6) continue;
      if (skipHolidays && isCourtOrFederalHolidayUtc(d)) continue;
      added++;
    }
    return d;
  }

  function computeTargetDate(inputEl) {
    var base = parseInputDateUtc(inputEl.value);
    if (!base) return { error: "missing", target: null };
    if (isDateOutOfBounds(base)) return { error: "bounds", target: null };

    var id = inputEl.id;
    var days = parseInt(inputEl.getAttribute("data-ics-days") || "10", 10);
    var selectEl = id ? document.querySelector('[data-cd-days-select="' + id + '"]') : null;
    if (selectEl && selectEl.value) {
      days = parseInt(selectEl.value, 10) || days;
    }
    var mailEl = id ? document.querySelector('[data-cd-mail-extra-for="' + id + '"]') : null;
    var mailExtra = mailEl && mailEl.checked ? parseInt(mailEl.getAttribute("data-mail-days") || "0", 10) : 0;
    var totalDays = days + mailExtra;
    var unit = inputEl.getAttribute("data-ics-unit") || "calendar";

    var target =
      unit === "judicial"
        ? addWorkingDays(base, totalDays, true)
        : unit === "business"
          ? addWorkingDays(base, totalDays, false)
          : addCalendarDays(base, totalDays);
    return { error: null, target: target, totalDays: totalDays };
  }

  function escapeIcsText(str) {
    return String(str || "")
      .replace(/\\\\/g, "\\\\\\\\")
      .replace(/;/g, "\\\\;")
      .replace(/,/g, "\\\\,")
      .replace(/\\r?\\n/g, "\\\\n");
  }

  function foldIcsLine(line) {
    var encoder = typeof TextEncoder !== "undefined" ? new TextEncoder() : null;
    if (!encoder || encoder.encode(line).length <= 75) return line;
    var out = "";
    var chunk = "";
    var chunkBytes = 0;
    for (var i = 0; i < line.length; i++) {
      var ch = line[i];
      var bLen = encoder.encode(ch).length;
      var limit = out.length === 0 ? 75 : 74;
      if (chunkBytes + bLen > limit) {
        out += (out.length === 0 ? "" : "\\r\\n ") + chunk;
        chunk = ch;
        chunkBytes = bLen;
      } else {
        chunk += ch;
        chunkBytes += bLen;
      }
    }
    if (chunk.length > 0) {
      out += (out.length === 0 ? "" : "\\r\\n ") + chunk;
    }
    return out;
  }

  function formatReadableUtc(d) {
    try {
      return new Intl.DateTimeFormat("en-US", {
        weekday: "long",
        month: "long",
        day: "numeric",
        year: "numeric",
        timeZone: "UTC",
      }).format(d);
    } catch (_e) {
      return d.toISOString().slice(0, 10);
    }
  }

  function updateDeadlinePreview(inputEl) {
    if (!inputEl) return null;
    var id = inputEl.id;
    var previewEl = id ? document.querySelector('[data-cd-deadline-preview="' + id + '"]') : null;
    if (!inputEl.value) {
      if (previewEl) {
        previewEl.textContent = "";
        previewEl.classList.remove("is-warning", "is-saved");
      }
      return null;
    }
    var calc = computeTargetDate(inputEl);
    if (calc.error === "bounds" || !calc.target) {
      if (previewEl) {
        previewEl.classList.remove("is-saved");
        previewEl.classList.add("is-warning");
        previewEl.textContent =
          calc.error === "bounds"
            ? "Check the year: enter a start date within the past year or next 5 years."
            : "Enter a valid start date to calculate your deadline.";
      }
      return null;
    }
    if (previewEl) {
      previewEl.classList.remove("is-warning", "is-saved");
      previewEl.textContent =
        "Calculated deadline: " +
        formatReadableUtc(calc.target) +
        " (+" +
        calc.totalDays +
        " days; reminder alerts 2 days early).";
    }
    return calc.target;
  }

  document.querySelectorAll("[data-cd-date-input]").forEach(function (inputEl) {
    var onChange = function () { updateDeadlinePreview(inputEl); };
    inputEl.addEventListener("input", onChange);
    inputEl.addEventListener("change", onChange);
    var id = inputEl.id;
    if (id) {
      var selectEl = document.querySelector('[data-cd-days-select="' + id + '"]');
      if (selectEl) selectEl.addEventListener("change", onChange);
      var mailEl = document.querySelector('[data-cd-mail-extra-for="' + id + '"]');
      if (mailEl) mailEl.addEventListener("change", onChange);
    }
  });

  document.querySelectorAll("[data-cd-use-today]").forEach(function (todayBtn) {
    todayBtn.addEventListener("click", function () {
      var targetId = todayBtn.getAttribute("data-cd-use-today");
      var inputEl = targetId ? document.getElementById(targetId) : null;
      if (!inputEl) return;
      inputEl.value = formatLocalInputDate(new Date());
      updateDeadlinePreview(inputEl);
      inputEl.focus();
    });
  });

  document.querySelectorAll("[data-cd-ics-btn]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var title = btn.getAttribute("data-ics-title") || "CivicDesk Deadline";
      var note = btn.getAttribute("data-ics-note") || "";
      var wfSlug = (btn.getAttribute("data-ics-slug") || "civicdesk").replace(/[^a-z0-9-]+/gi, "-").toLowerCase();
      var dateInputId = btn.getAttribute("data-date-input");
      var inputEl = dateInputId ? document.getElementById(dateInputId) : null;
      var previewEl = dateInputId ? document.querySelector('[data-cd-deadline-preview="' + dateInputId + '"]') : null;

      if (!inputEl || !inputEl.value) {
        if (previewEl) {
          previewEl.classList.remove("is-saved");
          previewEl.classList.add("is-warning");
          previewEl.textContent =
            "Enter the start date first (or tap 'Today') so we calculate the right deadline.";
        }
        if (inputEl) inputEl.focus();
        return;
      }

      var calc = computeTargetDate(inputEl);
      if (!calc.target) {
        updateDeadlinePreview(inputEl);
        inputEl.focus();
        return;
      }

      var target = calc.target;
      var endDay = addCalendarDays(target, 1);
      var stamp = formatUtcTimestamp(new Date());
      var ymd = formatIcsDate(target);
      var fileName = "deadline-" + wfSlug + "-" + ymd + ".ics";

      var lines = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//CivicDesk//Local Reminder//EN",
        "BEGIN:VEVENT",
        "UID:civicdesk-" + Date.now() + "-" + ymd + "@civicdesk.net",
        "DTSTAMP:" + stamp,
        "DTSTART;VALUE=DATE:" + ymd,
        "DTEND;VALUE=DATE:" + formatIcsDate(endDay),
        "SUMMARY:" + escapeIcsText(title),
        "DESCRIPTION:" + escapeIcsText(note),
        "BEGIN:VALARM",
        "ACTION:DISPLAY",
        "TRIGGER:-P2D",
        "DESCRIPTION:" + escapeIcsText("2 days until " + title),
        "END:VALARM",
        "END:VEVENT",
        "END:VCALENDAR"
      ].map(foldIcsLine);

      var ics = lines.join("\\r\\n") + "\\r\\n";
      var blob = new Blob([ics], { type: "text/calendar;charset=utf-8" });
      var url = URL.createObjectURL(blob);
      var a = document.createElement("a");
      a.href = url;
      a.download = fileName;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      setTimeout(function () { URL.revokeObjectURL(url); }, 1000);

      if (previewEl) {
        previewEl.classList.remove("is-warning");
        previewEl.classList.add("is-saved");
        previewEl.textContent =
          "Saved " +
          fileName +
          " for " +
          formatReadableUtc(target) +
          " — open it to add to your calendar.";
      }
    });
  });

  // 3. Print Hardening: auto-open closed cover slips & legal drawers in active view during printing
  function openDrawersForPrint() {
    document.querySelectorAll("[data-cd-print-open], [data-cd-cover-details]").forEach(function (det) {
      var parentBranch = det.closest(".cd-branch-details");
      if (parentBranch && !parentBranch.open) return;
      if (!det.open) {
        det.setAttribute("data-cd-temp-open", "true");
        det.open = true;
      }
    });
  }

  function restoreDrawersAfterPrint() {
    document.querySelectorAll('[data-cd-temp-open="true"]').forEach(function (det) {
      det.open = false;
      det.removeAttribute("data-cd-temp-open");
    });
  }

  window.addEventListener("beforeprint", openDrawersForPrint);
  window.addEventListener("afterprint", restoreDrawersAfterPrint);

  document.querySelectorAll("[data-cd-print]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      openDrawersForPrint();
      window.print();
    });
  });

  // 3b. Local Copy-to-Clipboard for Printable Legal Cover Slips (zero network, clipboard fallback)
  function copyTextLocal(text) {
    if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
      return navigator.clipboard.writeText(text);
    }
    return new Promise(function (resolve, reject) {
      try {
        var ta = document.createElement("textarea");
        ta.value = text;
        ta.setAttribute("readonly", "");
        ta.className = "cd-sr-only";
        document.body.appendChild(ta);
        ta.select();
        var ok = document.execCommand && document.execCommand("copy");
        document.body.removeChild(ta);
        if (ok) resolve();
        else reject(new Error("copy_unavailable"));
      } catch (err) {
        reject(err);
      }
    });
  }

  document.querySelectorAll("[data-cd-copy-slip]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var container = btn.closest(".cd-details-body");
      var slip = container ? container.querySelector(".cd-cover-slip") : null;
      var statusEl = container ? container.querySelector("[data-cd-copy-status]") : null;
      if (!slip) return;
      var parts = Array.prototype.slice
        .call(slip.querySelectorAll("p:not(.cd-slip-blanks):not(.cd-slip-heading)"))
        .map(function (p) { return (p.textContent || "").trim(); })
        .filter(Boolean);
      var payload = parts.join("\\n\\n");
      copyTextLocal(payload)
        .then(function () {
          if (statusEl) {
            statusEl.textContent = "Copied cover slip text.";
          }
        })
        .catch(function () {
          if (statusEl) {
            statusEl.textContent = "Select and copy the text above.";
          }
        });
    });
  });

  // 4. Accessible WAI-ARIA Tablist Branch Switcher for Single-URL Safety Flows (RAM only, zero URL changes)
  document.querySelectorAll("[data-cd-branch-group]").forEach(function (group, gIdx) {
    var items = Array.prototype.slice.call(
      group.querySelectorAll(":scope > [data-cd-branch-item]")
    );
    if (items.length < 2) return;

    var bar = document.createElement("div");
    bar.className = "cd-branch-tabs cd-no-print";
    bar.setAttribute("role", "tablist");
    bar.setAttribute("aria-label", "Choose your situation");

    var syncing = false;
    var buttons = items.map(function (det, idx) {
      var tabId = "cd-tab-" + gIdx + "-" + idx;
      var panelId = "cd-panel-" + gIdx + "-" + idx;
      var bodyEl = det.querySelector(":scope > .cd-details-body");
      if (bodyEl) {
        bodyEl.id = panelId;
        bodyEl.setAttribute("role", "tabpanel");
        bodyEl.setAttribute("aria-labelledby", tabId);
      }

      var btn = document.createElement("button");
      btn.type = "button";
      btn.id = tabId;
      btn.className = "cd-branch-pill";
      btn.setAttribute("role", "tab");
      if (bodyEl) btn.setAttribute("aria-controls", panelId);
      btn.textContent = det.getAttribute("data-branch-label") || ("Option " + (idx + 1));
      btn.setAttribute("aria-selected", idx === 0 ? "true" : "false");
      btn.setAttribute("tabindex", idx === 0 ? "0" : "-1");

      btn.addEventListener("click", function () {
        selectBranch(idx, false);
      });

      btn.addEventListener("keydown", function (ev) {
        var targetIdx = null;
        if (ev.key === "ArrowRight") targetIdx = (idx + 1) % items.length;
        else if (ev.key === "ArrowLeft") targetIdx = (idx - 1 + items.length) % items.length;
        else if (ev.key === "Home") targetIdx = 0;
        else if (ev.key === "End") targetIdx = items.length - 1;
        if (targetIdx !== null) {
          ev.preventDefault();
          selectBranch(targetIdx, true);
        }
      });

      det.addEventListener("toggle", function () {
        if (syncing) return;
        if (det.open) {
          selectBranch(idx, false);
        }
      });

      bar.appendChild(btn);
      return btn;
    });

    function selectBranch(activeIdx, moveFocus) {
      syncing = true;
      items.forEach(function (det, idx) {
        var isActive = idx === activeIdx;
        det.open = isActive;
        buttons[idx].setAttribute("aria-selected", isActive ? "true" : "false");
        buttons[idx].setAttribute("tabindex", isActive ? "0" : "-1");
      });
      syncing = false;
      if (moveFocus && buttons[activeIdx]) {
        buttons[activeIdx].focus();
      }
    }

    group.parentNode.insertBefore(bar, group);
    group.setAttribute("data-cd-branch-enhanced", "true");
    selectBranch(0, false);
  });
})();
`;
