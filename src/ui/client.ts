export const CLIENT_JS = `/* CivicDesk Progressive Enhancement — Zero Cookies, Zero Analytics, Volatile RAM Only */
(function () {
  "use strict";

  // 1. Contextual Quick Exit (runs ONLY when safety_sensitive Exit button exists)
  var exitLink = document.querySelector("[data-cd-exit]");
  if (exitLink) {
    var dest = exitLink.getAttribute("href") || "https://www.weather.gov";
    var triggerExit = function (ev) {
      if (ev) ev.preventDefault();
      window.location.replace(dest);
    };
    exitLink.addEventListener("click", triggerExit);

    var shiftTimes = [];
    window.addEventListener("keydown", function (ev) {
      if (ev.key === "Shift") {
        var now = Date.now();
        shiftTimes = shiftTimes.filter(function (t) { return now - t < 1500; });
        shiftTimes.push(now);
        if (shiftTimes.length >= 3) {
          triggerExit();
        }
      }
    });
  }

  // 2. Local RFC 5545 .ics Calendar Deadline Calculator (zero server PII, no silent today fallback)
  function formatIcsDate(d) {
    var y = d.getUTCFullYear();
    var m = String(d.getUTCMonth() + 1).padStart(2, "0");
    var day = String(d.getUTCDate()).padStart(2, "0");
    return "" + y + m + day;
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
    return new Date(Date.UTC(y, m - 1, day));
  }

  function addCalendarDays(baseDate, days) {
    var d = new Date(baseDate.getTime());
    d.setUTCDate(d.getUTCDate() + days);
    return d;
  }

  function addBusinessDays(baseDate, days) {
    var d = new Date(baseDate.getTime());
    var added = 0;
    while (added < days) {
      d.setUTCDate(d.getUTCDate() + 1);
      var wd = d.getUTCDay();
      if (wd !== 0 && wd !== 6) added++;
    }
    return d;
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
    var previewEl = id
      ? document.querySelector('[data-cd-deadline-preview="' + id + '"]')
      : null;
    var base = parseInputDateUtc(inputEl.value);
    if (!base) {
      if (previewEl) {
        previewEl.textContent = "";
        previewEl.classList.remove("is-warning", "is-saved");
      }
      return null;
    }
    var days = parseInt(inputEl.getAttribute("data-ics-days") || "10", 10);
    var unit = inputEl.getAttribute("data-ics-unit") || "calendar";
    var target = unit === "business" ? addBusinessDays(base, days) : addCalendarDays(base, days);
    if (previewEl) {
      previewEl.classList.remove("is-warning", "is-saved");
      previewEl.textContent =
        "Calculated deadline: " +
        formatReadableUtc(target) +
        " (calendar reminder alerts 2 days early).";
    }
    return target;
  }

  document.querySelectorAll("[data-cd-date-input]").forEach(function (inputEl) {
    var onChange = function () { updateDeadlinePreview(inputEl); };
    inputEl.addEventListener("input", onChange);
    inputEl.addEventListener("change", onChange);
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
      var days = parseInt(btn.getAttribute("data-ics-days") || "10", 10);
      var unit = btn.getAttribute("data-ics-unit") || "calendar";
      var note = btn.getAttribute("data-ics-note") || "";
      var dateInputId = btn.getAttribute("data-date-input");
      var inputEl = dateInputId ? document.getElementById(dateInputId) : null;
      var previewEl = dateInputId
        ? document.querySelector('[data-cd-deadline-preview="' + dateInputId + '"]')
        : null;

      var base = parseInputDateUtc(inputEl ? inputEl.value : "");
      if (!base) {
        if (previewEl) {
          previewEl.classList.remove("is-saved");
          previewEl.classList.add("is-warning");
          previewEl.textContent =
            "Enter the start date first (or tap 'Use today') so we calculate the right deadline.";
        }
        if (inputEl) inputEl.focus();
        return;
      }

      var target = unit === "business" ? addBusinessDays(base, days) : addCalendarDays(base, days);
      var endDay = addCalendarDays(target, 1);
      var stamp = formatIcsDate(new Date()) + "T120000Z";

      var ics = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//CivicDesk//Local Reminder//EN",
        "BEGIN:VEVENT",
        "UID:civicdesk-" + Date.now() + "@civicdesk.net",
        "DTSTAMP:" + stamp,
        "DTSTART;VALUE=DATE:" + formatIcsDate(target),
        "DTEND;VALUE=DATE:" + formatIcsDate(endDay),
        "SUMMARY:" + title.replace(/[\\r\\n]/g, " "),
        "DESCRIPTION:" + note.replace(/[\\r\\n]/g, " "),
        "BEGIN:VALARM",
        "ACTION:DISPLAY",
        "TRIGGER:-P2D",
        "DESCRIPTION:2 days until " + title,
        "END:VALARM",
        "END:VEVENT",
        "END:VCALENDAR"
      ].join("\\r\\n");

      var blob = new Blob([ics], { type: "text/calendar;charset=utf-8" });
      var url = URL.createObjectURL(blob);
      var a = document.createElement("a");
      a.href = url;
      a.download = "civicdesk-deadline.ics";
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      setTimeout(function () { URL.revokeObjectURL(url); }, 1000);

      if (previewEl) {
        previewEl.classList.remove("is-warning");
        previewEl.classList.add("is-saved");
        previewEl.textContent =
          "Saved civicdesk-deadline.ics for " +
          formatReadableUtc(target) +
          " — open it to add to Apple, Google, or Outlook Calendar.";
      }
    });
  });

  // 3. Print Hardening: auto-open closed legal cover slips during printing (Ctrl/Cmd+P or button)
  function openCoverSlipsForPrint() {
    document.querySelectorAll("[data-cd-cover-details]").forEach(function (det) {
      if (!det.open) {
        det.setAttribute("data-cd-temp-open", "true");
        det.open = true;
      }
    });
  }

  function restoreCoverSlipsAfterPrint() {
    document.querySelectorAll('[data-cd-temp-open="true"]').forEach(function (det) {
      det.open = false;
      det.removeAttribute("data-cd-temp-open");
    });
  }

  window.addEventListener("beforeprint", openCoverSlipsForPrint);
  window.addEventListener("afterprint", restoreCoverSlipsAfterPrint);

  document.querySelectorAll("[data-cd-print]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      openCoverSlipsForPrint();
      window.print();
    });
  });

  // 4. Local-Only Keystone Bridge Filter + Active Pill Styling & Reset on /bridges/
  var proofBoxes = Array.prototype.slice.call(
    document.querySelectorAll("[data-cd-proof-filter]")
  );
  if (proofBoxes.length > 0) {
    var cards = Array.prototype.slice.call(
      document.querySelectorAll("[data-bridge-proofs]")
    );
    var statusEl = document.getElementById("cd-bridge-status");
    var resetBtn = document.querySelector("[data-cd-filter-reset]");

    var updateFilter = function () {
      var selected = [];
      proofBoxes.forEach(function (cb) {
        var label = cb.closest(".cd-check-label");
        if (label) label.classList.toggle("is-checked", cb.checked);
        if (cb.checked) selected.push(cb.value);
      });
      var shown = 0;
      cards.forEach(function (card) {
        var req = (card.getAttribute("data-bridge-proofs") || "").split(",");
        var match =
          selected.length === 0 ||
          req.some(function (p) { return selected.indexOf(p) !== -1; });
        card.classList.toggle("cd-hidden", !match);
        if (match) shown++;
      });
      if (resetBtn) {
        resetBtn.classList.toggle("cd-hidden", selected.length === 0);
      }
      if (statusEl) {
        statusEl.textContent =
          selected.length === 0
            ? "Showing all " + shown + " legal bridges."
            : "Your selected letters unlock " + shown + " legal bridge" + (shown === 1 ? "." : "s.");
      }
    };

    proofBoxes.forEach(function (cb) {
      cb.addEventListener("change", updateFilter);
    });

    if (resetBtn) {
      resetBtn.addEventListener("click", function () {
        proofBoxes.forEach(function (cb) { cb.checked = false; });
        updateFilter();
      });
    }
  }

  // 5. Progressive-Enhancement RAM-Only Branch Switcher for Single-URL Safety Flows (zero URL changes)
  document.querySelectorAll("[data-cd-branch-group]").forEach(function (group) {
    var items = Array.prototype.slice.call(
      group.querySelectorAll(":scope > [data-cd-branch-item]")
    );
    if (items.length < 2) return;

    var bar = document.createElement("div");
    bar.className = "cd-branch-tabs cd-no-print";
    bar.setAttribute("role", "group");
    bar.setAttribute("aria-label", "Choose your path");

    var buttons = items.map(function (det, idx) {
      var btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cd-branch-pill";
      btn.textContent = det.getAttribute("data-branch-label") || ("Option " + (idx + 1));
      btn.setAttribute("aria-pressed", idx === 0 ? "true" : "false");
      btn.addEventListener("click", function () {
        selectBranch(idx);
      });
      bar.appendChild(btn);
      return btn;
    });

    function selectBranch(activeIdx) {
      items.forEach(function (det, idx) {
        var isActive = idx === activeIdx;
        det.open = isActive;
        buttons[idx].setAttribute("aria-pressed", isActive ? "true" : "false");
      });
    }

    group.parentNode.insertBefore(bar, group);
    group.setAttribute("data-cd-branch-enhanced", "true");
    selectBranch(0);
  });
})();
`;
