/* ==========================================================================
   DAI Yiran Portfolio — Homepage Data Binding & Interactions
   Loads data/facts.json and data/projects.json (pure vanilla JS)
   ========================================================================== */

(function () {
  "use strict";

  function getByPath(obj, path) {
    return path.split(".").reduce(function (acc, key) {
      return acc && Object.prototype.hasOwnProperty.call(acc, key) ? acc[key] : undefined;
    }, obj);
  }

  function formatFactValue(val, el) {
    if (val === undefined || val === null) return "";
    var decimals = el.getAttribute("data-decimals");
    if (decimals !== null && typeof val === "number") {
      return val.toFixed(parseInt(decimals, 10));
    }
    return String(val);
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

  function setupPortraitFallback() {
    var img = document.getElementById("profilePhoto");
    var fallback = document.getElementById("profileFallback");
    if (!img || !fallback) return;

    function showFallback() {
      img.hidden = true;
      fallback.hidden = false;
    }

    img.addEventListener("error", showFallback);
    if (img.complete && img.naturalWidth === 0) {
      showFallback();
    }
  }

  function hydrateFacts(facts) {
    document.querySelectorAll("[data-fact]").forEach(function (el) {
      var key = el.getAttribute("data-fact");
      var val = getByPath(facts, key);
      if (val !== undefined && val !== null && val !== "") {
        el.textContent = formatFactValue(val, el);
      }
    });

    // Badges
    if (Array.isArray(facts.badges)) {
      var statsBadges = document.getElementById("statsBadges");
      var aboutBadges = document.getElementById("aboutBadges");
      if (statsBadges) {
        statsBadges.innerHTML = "";
        facts.badges.forEach(function (b) {
          var span = document.createElement("span");
          span.className = "badge-dark";
          span.textContent = b;
          statsBadges.appendChild(span);
        });
      }
      if (aboutBadges) {
        aboutBadges.innerHTML = "";
        facts.badges.forEach(function (b) {
          var span = document.createElement("span");
          span.className = "tag-soft";
          span.textContent = b;
          aboutBadges.appendChild(span);
        });
      }
    }

    // Contact & social links
    if (facts.email) {
      var mailto = "mailto:" + facts.email;
      var heroEmail = document.getElementById("heroEmail");
      var contactEmail = document.getElementById("contactEmailLink");
      if (heroEmail) heroEmail.href = mailto;
      if (contactEmail) contactEmail.href = mailto;
    }

    if (facts.github) {
      var heroGithub = document.getElementById("heroGithub");
      var contactGithub = document.getElementById("contactGithubLink");
      if (heroGithub) heroGithub.href = facts.github;
      if (contactGithub) contactGithub.href = facts.github;
    }

    if (facts.linkedin && facts.linkedin.trim() !== "") {
      var heroLinkedin = document.getElementById("heroLinkedin");
      var contactLinkedin = document.getElementById("contactLinkedinLink");
      if (heroLinkedin) {
        heroLinkedin.href = facts.linkedin;
        heroLinkedin.hidden = false;
      }
      if (contactLinkedin) {
        contactLinkedin.href = facts.linkedin;
        contactLinkedin.hidden = false;
      }
    }

    // Optional Hobbies & Interests (only shown if populated in facts.json)
    if (Array.isArray(facts.hobbies) && facts.hobbies.length > 0) {
      var hobbiesCard = document.getElementById("hobbiesCard");
      var hobbiesList = document.getElementById("hobbiesList");
      if (hobbiesCard && hobbiesList) {
        hobbiesList.innerHTML = "";
        facts.hobbies.forEach(function (h) {
          var li = document.createElement("li");
          li.className = "skill-pill";
          li.textContent = h;
          hobbiesList.appendChild(li);
        });
        hobbiesCard.hidden = false;
      }
    }
  }

  function formatProjectDesc(project, facts) {
    if (!facts) return project.desc;
    if (project.id === "taitong") {
      var lev = typeof facts.levelling_misclosure_m === "number"
        ? facts.levelling_misclosure_m.toFixed(3)
        : facts.levelling_misclosure_m;
      return "Closed traverse better than " + facts.traverse_ratio +
        ", levelling misclosure " + lev + " m, " +
        facts.detail_points + " detail points reduced and contoured by Python script.";
    }
    if (project.id === "survey-camp" && facts.survey_camp) {
      var sc = facts.survey_camp;
      var levMm = Math.round(sc.levelling_misclosure_m * 1000);
      return "Link traverse at " + sc.traverse_ratio +
        " and levelling loop closing to " + levMm + " mm; set out " +
        sc.chainages + " road-curve chainages, " + sc.within_10mm +
        " within 10 mm on independent check, and caught another group's instrument-mode error.";
    }
    if (project.id === "hk-dtm" && facts.dtm) {
      return "Applied my LSGI3242A polynomial and IDW interpolation code to " +
        facts.dtm.points_used + " Tai Tong survey points; leave-one-out RMSE " +
        facts.dtm.rmse_poly_m.toFixed(3) + " m vs " + facts.dtm.rmse_idw_m.toFixed(3) + " m.";
    }
    if (project.id === "insar" && typeof facts.insar_public_max_mm_yr === "number") {
      return "Subsidence mapping from public InSAR data in California's Central Valley, peaking at " +
        String(facts.insar_public_max_mm_yr).replace("-", "−") + " mm/yr.";
    }
    if (project.id === "postgis" && facts.postgis_records) {
      return facts.postgis_records + " facility records with constraints, spatial views, coverage queries and QA scripts.";
    }
    return project.desc;
  }

  function renderProjects(projects, facts, activeFilter) {
    var grid = document.getElementById("projectsGrid");
    if (!grid) return;

    var readyProjects = projects.filter(function (p) {
      return p.ready === true;
    });

    var filtered = activeFilter === "All"
      ? readyProjects
      : readyProjects.filter(function (p) {
          return p.category === activeFilter;
        });

    grid.innerHTML = "";

    filtered.forEach(function (project) {
      var card = document.createElement("article");
      card.className = "project-card";
      card.setAttribute("data-category", project.category);

      var thumb = document.createElement("a");
      thumb.className = "project-thumb";
      thumb.href = project.link;
      thumb.setAttribute("aria-label", "Open " + project.title);

      var img = document.createElement("img");
      img.src = project.img;
      img.alt = project.title;
      img.loading = "lazy";
      thumb.appendChild(img);

      var body = document.createElement("div");
      body.className = "project-body";

      var cat = document.createElement("span");
      cat.className = "project-category";
      cat.textContent = project.category;

      var title = document.createElement("h3");
      title.className = "project-title";
      title.textContent = project.title;

      var desc = document.createElement("p");
      desc.className = "project-desc";
      desc.textContent = formatProjectDesc(project, facts);

      var tags = document.createElement("div");
      tags.className = "project-tags";
      (project.tags || []).slice(0, 4).forEach(function (t) {
        var span = document.createElement("span");
        span.className = "project-tag";
        span.textContent = t;
        tags.appendChild(span);
      });

      var link = document.createElement("a");
      link.className = "project-link";
      link.href = project.link;
      link.innerHTML = 'View Project Details <span aria-hidden="true">→</span>';

      body.appendChild(cat);
      body.appendChild(title);
      body.appendChild(desc);
      body.appendChild(tags);
      body.appendChild(link);

      card.appendChild(thumb);
      card.appendChild(body);
      grid.appendChild(card);
    });
  }

  function init() {
    setupMobileNav();
    setupPortraitFallback();

    var allProjects = [];
    var factsData = null;

    Promise.all([
      fetch("data/facts.json", { cache: "no-store" }).then(function (r) {
        if (!r.ok) throw new Error("Failed to load data/facts.json");
        return r.json();
      }),
      fetch("data/projects.json", { cache: "no-store" }).then(function (r) {
        if (!r.ok) throw new Error("Failed to load data/projects.json");
        return r.json();
      })
    ])
      .then(function (results) {
        factsData = results[0];
        allProjects = results[1];
        hydrateFacts(factsData);
        renderProjects(allProjects, factsData, "All");
      })
      .catch(function (err) {
        console.error(err);
      });

    var filterButtons = document.querySelectorAll(".filter-btn");
    filterButtons.forEach(function (btn) {
      btn.addEventListener("click", function () {
        var filter = btn.getAttribute("data-filter") || "All";
        filterButtons.forEach(function (b) {
          b.classList.toggle("is-active", b === btn);
        });
        renderProjects(allProjects, factsData, filter);
      });
    });

    var viewAllBtn = document.getElementById("viewAllProjectsBtn");
    if (viewAllBtn) {
      viewAllBtn.addEventListener("click", function () {
        filterButtons.forEach(function (b) {
          b.classList.toggle("is-active", b.getAttribute("data-filter") === "All");
        });
        renderProjects(allProjects, factsData, "All");
        var projectsSection = document.getElementById("projects");
        if (projectsSection) {
          projectsSection.scrollIntoView({ behavior: "smooth" });
        }
      });
    }
  }

  document.addEventListener("DOMContentLoaded", init);
})();
