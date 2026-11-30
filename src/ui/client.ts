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

  // 2. Local RFC 5545 .ics Calendar Deadline Generator (zero server PII)
  function formatIcsDate(d) {
    var y = d.getUTCFullYear();
    var m = String(d.getUTCMonth() + 1).padStart(2, "0");
    var day = String(d.getUTCDate()).padStart(2, "0");
    return "" + y + m + day;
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

  document.querySelectorAll("[data-cd-ics-btn]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var title = btn.getAttribute("data-ics-title") || "CivicDesk Deadline";
      var days = parseInt(btn.getAttribute("data-ics-days") || "10", 10);
      var unit = btn.getAttribute("data-ics-unit") || "calendar";
      var note = btn.getAttribute("data-ics-note") || "";
      var dateInputId = btn.getAttribute("data-date-input");
      var inputEl = dateInputId ? document.getElementById(dateInputId) : null;

      var base = new Date();
      if (inputEl && inputEl.value) {
        var parts = inputEl.value.split("-");
        if (parts.length === 3) {
          base = new Date(Date.UTC(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2])));
        }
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
    });
  });

  // 3. One-tap Print Action Pass / Cover Slip
  document.querySelectorAll("[data-cd-print]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      window.print();
    });
  });

  // 4. Local-Only Keystone Bridge Filter on /bridges/ (zero cookies, RAM only)
  var proofBoxes = Array.prototype.slice.call(
    document.querySelectorAll("[data-cd-proof-filter]")
  );
  if (proofBoxes.length > 0) {
    var cards = Array.prototype.slice.call(
      document.querySelectorAll("[data-bridge-proofs]")
    );
    var statusEl = document.getElementById("cd-bridge-status");
    var updateFilter = function () {
      var selected = proofBoxes
        .filter(function (cb) { return cb.checked; })
        .map(function (cb) { return cb.value; });
      var shown = 0;
      cards.forEach(function (card) {
        var req = (card.getAttribute("data-bridge-proofs") || "").split(",");
        var match =
          selected.length === 0 ||
          req.some(function (p) { return selected.indexOf(p) !== -1; });
        card.classList.toggle("cd-hidden", !match);
        if (match) shown++;
      });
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
  }
})();
`;
