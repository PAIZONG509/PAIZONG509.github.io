/* ==========================================================================
   main.js — behaviour for the portfolio page.

   Deliberately dependency-free: the whole site is three files, which keeps
   the HTTP request count low and makes the network analysis in the report
   (DNS -> TCP -> TLS -> HTTP/2 -> resources) easy to reason about.
   ========================================================================== */

(function () {
  "use strict";

  var cfg = window.SITE_CONFIG || {};

  /* ------------------------------------------------------------------ data
     Fill every element that asks for a value from config.js. */
  function applyConfig() {
    document.querySelectorAll("[data-bind]").forEach(function (el) {
      var key = el.getAttribute("data-bind");
      if (cfg[key]) el.textContent = cfg[key];
    });
    document.querySelectorAll("[data-bind-href]").forEach(function (el) {
      var key = el.getAttribute("data-bind-href");
      if (!cfg[key]) return;
      el.setAttribute("href",
        key === "email" ? "mailto:" + cfg[key] : "https://github.com/" + cfg[key]);
    });
    var year = document.getElementById("year");
    if (year) year.textContent = String(new Date().getFullYear());
    var dep = document.getElementById("deployed");
    if (dep && cfg.deployed) {
      dep.textContent = cfg.deployed;
      dep.setAttribute("datetime", cfg.deployed);
    }
    if (cfg.name) document.title = cfg.name + " — Computer Science Portfolio";
  }

  /* ------------------------------------------------------------------ theme */
  var THEME_KEY = "portfolio-theme";

  function setTheme(theme) {
    document.documentElement.setAttribute("data-theme", theme);
    try { localStorage.setItem(THEME_KEY, theme); } catch (e) { /* private mode */ }
  }

  function initTheme() {
    var stored = null;
    try { stored = localStorage.getItem(THEME_KEY); } catch (e) { /* ignore */ }
    var prefersLight = window.matchMedia &&
      window.matchMedia("(prefers-color-scheme: light)").matches;
    setTheme(stored || (prefersLight ? "light" : "dark"));

    var btn = document.getElementById("theme-toggle");
    if (!btn) return;
    btn.addEventListener("click", function () {
      var current = document.documentElement.getAttribute("data-theme");
      setTheme(current === "dark" ? "light" : "dark");
    });
  }

  /* ------------------------------------------------------------- mobile nav */
  function initNav() {
    var toggle = document.getElementById("nav-toggle");
    var menu = document.getElementById("nav-menu");
    if (!toggle || !menu) return;

    toggle.addEventListener("click", function () {
      var open = menu.classList.toggle("is-open");
      toggle.setAttribute("aria-expanded", String(open));
    });

    menu.addEventListener("click", function (event) {
      if (event.target.tagName === "A") {
        menu.classList.remove("is-open");
        toggle.setAttribute("aria-expanded", "false");
      }
    });
  }

  /* ------------------------------------------------------------ typed text */
  function initTyped() {
    var el = document.getElementById("typed");
    if (!el) return;
    var phrases = [
      "network protocols.",
      "MapReduce jobs.",
      "Spark pipelines.",
      "measurable systems."
    ];
    var phrase = 0, char = 0, deleting = false;

    function tick() {
      var word = phrases[phrase];
      char += deleting ? -1 : 1;
      el.textContent = word.slice(0, char);

      var delay = deleting ? 38 : 74;
      if (!deleting && char === word.length) {
        deleting = true;
        delay = 1500;
      } else if (deleting && char === 0) {
        deleting = false;
        phrase = (phrase + 1) % phrases.length;
        delay = 260;
      }
      window.setTimeout(tick, delay);
    }
    tick();
  }

  /* --------------------------------------------------------- project filter */
  function initFilters() {
    var chips = document.querySelectorAll("[data-filter]");
    var cards = document.querySelectorAll("#project-grid .card");
    chips.forEach(function (chip) {
      chip.addEventListener("click", function () {
        chips.forEach(function (c) { c.classList.remove("is-active"); });
        chip.classList.add("is-active");
        var want = chip.getAttribute("data-filter");
        cards.forEach(function (card) {
          var tags = (card.getAttribute("data-tags") || "").split(" ");
          var show = want === "all" || tags.indexOf(want) !== -1;
          card.classList.toggle("is-hidden", !show);
        });
      });
    });
  }

  /* --------------------------------------------------- scroll spy + shadow */
  function initScrollSpy() {
    var links = Array.prototype.slice.call(
      document.querySelectorAll('.nav__menu a[href^="#"]'));
    var sections = links
      .map(function (link) { return document.querySelector(link.getAttribute("href")); })
      .filter(Boolean);
    if (!sections.length || !("IntersectionObserver" in window)) return;

    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        links.forEach(function (link) {
          var active = link.getAttribute("href") === "#" + entry.target.id;
          link.classList.toggle("is-current", active);
        });
      });
    }, { rootMargin: "-45% 0px -50% 0px" });

    sections.forEach(function (section) { observer.observe(section); });
  }

  /* ------------------------------------------------------------------ boot */
  document.addEventListener("DOMContentLoaded", function () {
    applyConfig();
    initTheme();
    initNav();
    initTyped();
    initFilters();
    initScrollSpy();
  });
}());
