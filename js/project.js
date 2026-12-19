/* ==========================================================================
   DAI Yiran Portfolio — Shared Project Detail Page Helpers
   - Hydrates [data-fact] from ../../data/facts.json
   - Parses CSV files cleanly into HTML tables
   - Mobile navigation toggle & image click-to-zoom lightbox
   ========================================================================== */

(function () {
  "use strict";

  function getByPath(obj, path) {
    return path.split(".").reduce(function (acc, key) {
      return acc && Object.prototype.hasOwnProperty.call(acc, key) ? acc[key] : undefined;
    }, obj);
  }

  function formatValue(val, el) {
    if (val === undefined || val === null) return "";
    var mult = el.getAttribute("data-mult");
    var decimals = el.getAttribute("data-decimals");
    var out = val;
    if (typeof out === "number") {
      if (mult !== null) out = out * parseFloat(mult);
      if (decimals !== null) out = out.toFixed(parseInt(decimals, 10));
    }
    return String(out).replace(/^-/, "−");
  }

  function parseCSV(text) {
    var rows = [];
    var row = [];
    var field = "";
    var inQuotes = false;

    for (var i = 0; i < text.length; i++) {
      var ch = text[i];
      var next = text[i + 1];

      if (inQuotes) {
        if (ch === '"' && next === '"') {
          field += '"';
          i++;
        } else if (ch === '"') {
          inQuotes = false;
        } else {
          field += ch;
        }
      } else {
        if (ch === '"') {
          inQuotes = true;
        } else if (ch === ",") {
          row.push(field);
          field = "";
        } else if (ch === "\r" && next === "\n") {
          row.push(field);
          rows.push(row);
          row = [];
          field = "";
          i++;
        } else if (ch === "\n") {
          row.push(field);
          rows.push(row);
          row = [];
          field = "";
        } else {
          field += ch;
        }
      }
    }
    if (field.length > 0 || row.length > 0) {
      row.push(field);
      rows.push(row);
    }
    return rows.filter(function (r) {
      return r.some(function (cell) {
        return cell.trim() !== "";
      });
    });
  }

  function setupMobileNav() {
    var toggle = document.getElementById("navToggle");
    var nav = document.getElementById("siteNav");
    if (!toggle || !nav) return;

    toggle.addEventListener("click", function () {
      var isOpen = nav.classList.toggle("is-open");
      toggle.setAttribute("aria-expanded", String(isOpen));
    });

    nav.querySelectorAll("a").forEach(function (link) {
      link.addEventListener("click", function () {
        nav.classList.remove("is-open");
        toggle.setAttribute("aria-expanded", "false");
      });
    });
  }

  function setupLightbox() {
    var imgs = document.querySelectorAll(".figure-card img");
    if (!imgs.length) return;

    var overlay = document.createElement("div");
    overlay.className = "lightbox";
    overlay.setAttribute("role", "dialog");
    overlay.setAttribute("aria-modal", "true");
    overlay.setAttribute("aria-label", "Image preview");
    overlay.innerHTML =
      '<button class="lightbox-close" type="button" aria-label="Close preview">&times;</button>' +
      '<div class="lightbox-inner">' +
      '  <img src="" alt="">' +
      '  <div class="lightbox-caption"></div>' +
      '</div>';
    document.body.appendChild(overlay);

    var previewImg = overlay.querySelector("img");
    var previewCap = overlay.querySelector(".lightbox-caption");
    var closeBtn = overlay.querySelector(".lightbox-close");

    function close() {
      overlay.classList.remove("is-open");
      document.body.style.overflow = "";
    }

    imgs.forEach(function (img) {
      img.addEventListener("click", function () {
        previewImg.src = img.currentSrc || img.src;
        previewImg.alt = img.alt || "";
        var fig = img.closest("figure");
        var cap = fig ? fig.querySelector("figcaption") : null;
        previewCap.textContent = cap ? cap.textContent : img.alt || "";
        overlay.classList.add("is-open");
        document.body.style.overflow = "hidden";
      });
    });

    closeBtn.addEventListener("click", close);
    overlay.addEventListener("click", function (e) {
      if (e.target === overlay) close();
    });
    document.addEventListener("keydown", function (e) {
      if (e.key === "Escape" && overlay.classList.contains("is-open")) close();
    });
  }

  function hydrateFacts() {
    return fetch("../../data/facts.json", { cache: "no-store" })
      .then(function (r) {
        if (!r.ok) throw new Error("Failed to load facts.json");
        return r.json();
      })
      .then(function (facts) {
        document.querySelectorAll("[data-fact]").forEach(function (el) {
          var key = el.getAttribute("data-fact");
          var val = getByPath(facts, key);
          if (val !== undefined && val !== null && val !== "") {
            el.textContent = formatValue(val, el);
          }
        });
        return facts;
      })
      .catch(function (err) {
        console.error(err);
      });
  }

  window.PortfolioCSV = {
    parse: parseCSV,
    fetch: function (url) {
      return fetch(url, { cache: "no-store" })
        .then(function (r) {
          if (!r.ok) throw new Error("Failed to load " + url);
          return r.text();
        })
        .then(parseCSV);
    }
  };

  document.addEventListener("DOMContentLoaded", function () {
    setupMobileNav();
    setupLightbox();
    hydrateFacts();
  });
})();
