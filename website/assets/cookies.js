/*
 * Cookie consent for the ZeroJunk website.
 *
 * The site sets no optional cookies today. Any future analytics or marketing script must be
 * added like this, so it only runs after consent:
 *   <script type="text/plain" data-cookie-category="analytics" src="..."></script>
 *
 * The visitor's choice is saved in localStorage under "zerojunk-consent" (strictly necessary).
 */
(function () {
  "use strict";
  var KEY = "zerojunk-consent";
  var VERSION = 1;
  var OPTIONAL = ["analytics", "marketing"];

  function read() {
    try {
      var value = JSON.parse(localStorage.getItem(KEY));
      return value && value.version === VERSION ? value : null;
    } catch (e) {
      return null;
    }
  }

  function activateScripts(consent) {
    document.querySelectorAll('script[type="text/plain"][data-cookie-category]').forEach(function (old) {
      if (!consent[old.dataset.cookieCategory] || old.dataset.activated) return;
      var script = document.createElement("script");
      Array.prototype.forEach.call(old.attributes, function (attr) {
        if (attr.name !== "type" && attr.name !== "data-cookie-category") script.setAttribute(attr.name, attr.value);
      });
      script.text = old.text;
      old.dataset.activated = "true";
      old.after(script);
    });
  }

  function save(choices) {
    var previous = read();
    var consent = { version: VERSION, savedAt: new Date().toISOString() };
    OPTIONAL.forEach(function (c) { consent[c] = !!choices[c]; });
    try { localStorage.setItem(KEY, JSON.stringify(consent)); } catch (e) { /* private mode */ }
    hideBanner();
    // Scripts that already ran can't be unloaded; reload so a withdrawn consent takes effect.
    var withdrawn = previous && OPTIONAL.some(function (c) { return previous[c] && !consent[c]; });
    if (withdrawn) { window.location.reload(); return; }
    activateScripts(consent);
    announce("Your cookie choices are saved.");
  }

  // ---------- UI ----------

  var banner, dialog, live;

  function el(html) {
    var t = document.createElement("template");
    t.innerHTML = html.trim();
    return t.content.firstChild;
  }

  function announce(text) {
    if (!live) {
      live = el('<div class="visually-hidden" role="status" aria-live="polite"></div>');
      document.body.appendChild(live);
    }
    live.textContent = text;
  }

  function showBanner() {
    if (banner) return;
    banner = el(
      '<section class="cookie-banner" aria-label="Cookie choices">' +
        '<p><strong>Cookies on ZeroJunk.</strong> We only use what\'s needed to run this site. ' +
        'You can allow optional cookies if we add them later. ' +
        '<a href="/cookies">Cookie policy</a></p>' +
        '<div class="cookie-actions">' +
          '<button type="button" class="btn btn-secondary" data-cookie="reject">Reject optional</button>' +
          '<button type="button" class="btn btn-secondary" data-cookie="manage">Manage cookies</button>' +
          '<button type="button" class="btn btn-primary" data-cookie="accept">Accept all</button>' +
        "</div>" +
      "</section>"
    );
    banner.addEventListener("click", function (e) {
      var action = e.target.getAttribute("data-cookie");
      if (action === "accept") save({ analytics: true, marketing: true });
      if (action === "reject") save({});
      if (action === "manage") openPreferences();
    });
    document.body.appendChild(banner);
  }

  function hideBanner() {
    if (banner) { banner.remove(); banner = null; }
  }

  function row(id, title, text, locked) {
    return (
      '<div class="cookie-row">' +
        '<div><label for="cookie-' + id + '"><strong>' + title + "</strong></label>" +
        '<p id="cookie-' + id + '-desc">' + text + "</p></div>" +
        '<input type="checkbox" role="switch" class="switch" id="cookie-' + id + '" name="' + id + '"' +
        ' aria-describedby="cookie-' + id + '-desc"' + (locked ? " checked disabled" : "") + ">" +
      "</div>"
    );
  }

  function openPreferences() {
    if (!dialog) {
      dialog = el(
        '<dialog class="cookie-dialog" aria-labelledby="cookie-title">' +
          '<form method="dialog">' +
            '<h2 id="cookie-title">Manage cookies</h2>' +
            "<p>Choose which cookies ZeroJunk's website may use. You can change this anytime from " +
            "“Manage cookies” at the bottom of every page.</p>" +
            row("necessary", "Strictly necessary", "Remembers these choices. Always on, because the site can't work without it.", true) +
            row("analytics", "Analytics", "Would help us understand which pages are useful. We don't use any analytics today.") +
            row("marketing", "Marketing", "Would measure whether our ads work. We don't use any marketing cookies today.") +
            '<div class="cookie-actions">' +
              '<button type="button" class="btn btn-secondary" data-cookie="reject">Reject optional</button>' +
              '<button type="button" class="btn btn-primary" data-cookie="save">Save choices</button>' +
            "</div>" +
            '<button type="button" class="dialog-close" data-cookie="close" aria-label="Close">×</button>' +
          "</form>" +
        "</dialog>"
      );
      dialog.addEventListener("click", function (e) {
        var action = e.target.getAttribute("data-cookie");
        if (e.target === dialog || action === "close") dialog.close();
        if (action === "reject") { save({}); dialog.close(); }
        if (action === "save") {
          var choices = {};
          OPTIONAL.forEach(function (c) { choices[c] = dialog.querySelector("#cookie-" + c).checked; });
          save(choices);
          dialog.close();
        }
      });
      document.body.appendChild(dialog);
    }
    var consent = read() || {};
    OPTIONAL.forEach(function (c) { dialog.querySelector("#cookie-" + c).checked = !!consent[c]; });
    dialog.showModal();
  }

  document.addEventListener("click", function (e) {
    var trigger = e.target.closest("[data-open-cookie-settings]");
    if (trigger) { e.preventDefault(); openPreferences(); }
  });

  window.ZeroJunkCookies = { open: openPreferences, read: read };

  var existing = read();
  if (existing) activateScripts(existing); else showBanner();
})();
