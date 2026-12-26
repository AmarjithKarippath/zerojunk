(function () {
  "use strict";
  var config = window.ZEROJUNK_CONFIG || {};
  var placeholders = {
    email: "[contact email]",
    operatorName: "[operator name]",
    operatorAddress: "[postal address]",
    governingLaw: "[country/state]",
  };

  // Fill [data-config] elements from site-config.js.
  document.querySelectorAll("[data-config]").forEach(function (el) {
    var key = el.getAttribute("data-config");
    var value = config[key] || placeholders[key] || "";
    el.textContent = value;
    if (key === "email" && config.email && el.tagName === "A") {
      el.href = "mailto:" + config.email;
    }
  });

  // Waitlist links: email with a ready subject line.
  document.querySelectorAll("[data-waitlist]").forEach(function (el) {
    if (config.email) {
      el.href = "mailto:" + config.email + "?subject=" + encodeURIComponent("Add me to the ZeroJunk waitlist");
    }
  });

  // Store buttons: link when live, otherwise "Coming soon".
  var stores = {
    ios: { url: config.appStoreUrl, live: "Download on the App Store", soon: "App Store · coming soon" },
    android: { url: config.googlePlayUrl, live: "Get it on Google Play", soon: "Google Play · coming soon" },
  };
  document.querySelectorAll("[data-download]").forEach(function (el) {
    var store = stores[el.getAttribute("data-download")];
    var label = el.querySelector("[data-download-label]");
    if (!store) {
      // The header "Get the app" button: go to the download section.
      return;
    }
    if (store.url) {
      el.href = store.url;
      el.rel = "noopener";
      if (label) label.textContent = store.live;
    } else {
      el.removeAttribute("href");
      el.setAttribute("aria-disabled", "true");
      el.classList.add("is-soon");
      if (label) label.textContent = store.soon;
    }
  });

  // Waiting list forms: send to /api/waitlist; if storage isn't set up yet, fall back to email.
  var waitlistMessages = {
    joined: "You're on the list. We'll email you when the iPhone app launches.",
    invalid: "Please enter a valid email address.",
  };
  function fallbackMessage(status, email) {
    var to = config.email || "hello@zerojunk.co";
    status.className = "wl-status err";
    status.textContent = "We couldn't save that just now. ";
    var link = document.createElement("a");
    link.href = "mailto:" + to + "?subject=" + encodeURIComponent("Add me to the ZeroJunk waiting list") +
      "&body=" + encodeURIComponent("Please add " + email + " to the iPhone launch list.");
    link.textContent = "Email us to join instead";
    status.appendChild(link);
  }
  // Visitors from an app share card arrive with ?ref=share-warn (or -recommend, -swap, -month).
  // Kept for the visit and added to the sign-up source, so we can count sign-ups from shares.
  var ref = new URLSearchParams(location.search).get("ref");
  try {
    if (ref && /^[a-z0-9-]{1,24}$/.test(ref)) sessionStorage.setItem("zjRef", ref); else ref = sessionStorage.getItem("zjRef");
  } catch (e) { ref = ref && /^[a-z0-9-]{1,24}$/.test(ref) ? ref : null; }
  if (ref) {
    document.querySelectorAll('[data-waitlist-form] input[name="source"]').forEach(function (input) {
      input.value = input.value + "+" + ref;
    });
  }

  document.querySelectorAll("[data-waitlist-form]").forEach(function (form) {
    var status = form.querySelector(".wl-status");
    form.addEventListener("submit", function (event) {
      event.preventDefault();
      var email = form.elements.email.value.trim();
      if (!form.elements.email.checkValidity()) {
        status.className = "wl-status err";
        status.textContent = waitlistMessages.invalid;
        return;
      }
      var button = form.querySelector("button");
      button.disabled = true;
      status.className = "wl-status";
      status.textContent = "Adding you…";
      fetch(form.action, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json" },
        body: JSON.stringify({ email: email, source: form.elements.source.value, company: form.elements.company.value }),
      })
        .then(function (res) { return res.json().catch(function () { return {}; }).then(function (data) { return { ok: res.ok, data: data }; }); })
        .then(function (r) {
          if (r.ok && r.data.result === "joined") {
            status.className = "wl-status ok";
            status.textContent = waitlistMessages.joined;
            form.classList.add("is-done");
          } else if (r.data.result === "invalid") {
            status.className = "wl-status err";
            status.textContent = waitlistMessages.invalid;
          } else {
            fallbackMessage(status, email);
          }
        })
        .catch(function () { fallbackMessage(status, email); })
        .then(function () { button.disabled = false; });
    });
  });
  // After a no-JavaScript form post the Worker sends people back with ?waitlist=...
  var joined = new URLSearchParams(location.search).get("waitlist");
  var firstStatus = document.querySelector("[data-waitlist-form] .wl-status");
  if (joined && firstStatus) {
    if (joined === "joined" || joined === "invalid") {
      firstStatus.className = "wl-status " + (joined === "joined" ? "ok" : "err");
      firstStatus.textContent = waitlistMessages[joined];
    } else {
      fallbackMessage(firstStatus, "my email address");
    }
  }

  document.querySelectorAll("[data-year]").forEach(function (el) {
    el.textContent = String(new Date().getFullYear());
  });
})();
