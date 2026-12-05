// Wait Sign page: live CYD preview, TRMNL copy blocks, ride picker.
(function () {
  "use strict";
  var API = "https://api.themeparks.wiki/v1/entity/";

  // Same defaults as the firmware.
  var DEFAULTS = [
    ["b2260923-9315-40fd-9c6b-44dd811dbe64", "Space Mountain"],
    ["9d4d5229-7142-44b6-b4fb-528920969a2c", "Seven Dwarfs Mine Train"],
    ["86a41273-5f15-4b54-93b6-829f140e5161", "Peter Pan's Flight"],
    ["2551a77d-023f-4ab1-9a19-8afec0190f39", "Haunted Mansion"],
    ["de3309ca-97d5-4211-bffe-739fed47e92f", "Big Thunder Mountain"],
    ["5a43d1a7-ad53-4d25-abfe-25625f0da304", "TRON Lightcycle / Run"]
  ];
  var TRIP_NAME = "Walt Disney World";
  var TRIP_DATE = "2027-06-01";

  function el(tag, attrs, kids) {
    var n = document.createElement(tag);
    if (attrs) for (var k in attrs) {
      if (k === "text") n.textContent = attrs[k];
      else if (k === "style") n.style.cssText = attrs[k];
      else n.setAttribute(k, attrs[k]);
    }
    (kids || []).forEach(function (c) { if (c) n.appendChild(c); });
    return n;
  }

  function waitColor(w) {
    if (w <= 20) return "var(--green)";
    if (w <= 45) return "var(--yellow)";
    if (w <= 75) return "var(--orange)";
    return "var(--red)";
  }

  // ---------- Live screen ----------
  var screen = document.getElementById("live-screen");
  var rides = DEFAULTS.map(function (d) { return { id: d[0], label: d[1], status: null, wait: null }; });

  function fetchRide(r) {
    return fetch(API + r.id + "/live").then(function (res) {
      if (!res.ok) throw new Error(res.status);
      return res.json();
    }).then(function (data) {
      var live = (data.liveData || [])[0];
      if (!live) { r.status = "CLOSED"; return; }
      r.status = live.status || "UNKNOWN";
      var sb = live.queue && live.queue.STANDBY;
      r.wait = sb && typeof sb.waitTime === "number" ? sb.waitTime : null;
    }).catch(function () { r.status = "ERROR"; });
  }

  function rideScreen(r) {
    var body;
    if (r.status === null || r.status === "ERROR") {
      body = el("span", { "class": "scr-word", style: "color:var(--grey);font-size:8cqw", text: "Checking the line..." });
    } else if (r.status === "DOWN") {
      body = el("span", { "class": "scr-word", style: "color:var(--red)", text: "DOWN" });
    } else if (r.status === "REFURBISHMENT") {
      body = el("span", { "class": "scr-word", style: "color:var(--grey)", text: "REFURB" });
    } else if (r.status !== "OPERATING") {
      body = el("span", { "class": "scr-word", style: "color:var(--grey)", text: "CLOSED" });
    } else if (r.wait === null) {
      body = el("span", { "class": "scr-word", style: "color:var(--green)", text: "OPEN" });
    } else {
      body = el("div", { style: "display:flex;align-items:center;gap:3cqw" }, [
        el("span", { "class": "scr-num", style: "color:" + waitColor(r.wait), text: String(r.wait) }),
        el("span", { "class": "scr-min", text: "min" })
      ]);
    }
    return el("div", { "class": "scr" }, [
      el("div", { "class": "scr-head", text: r.label }),
      el("div", { "class": "scr-body" }, [body]),
      el("div", { "class": "scr-foot" }, [
        el("span", { text: "Updated just now" }),
        el("span", { text: "ThemeParks.wiki" })
      ])
    ]);
  }

  function daysUntil(dateStr) {
    var p = dateStr.split("-").map(Number);
    var now = new Date();
    var a = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
    var b = Date.UTC(p[0], p[1] - 1, p[2]);
    return Math.round((b - a) / 86400000);
  }

  function countdownScreen() {
    var d = daysUntil(TRIP_DATE);
    return el("div", { "class": "scr scr-count" }, [
      el("div", { "class": "scr-head", text: "Countdown" }),
      el("div", { "class": "scr-body" }, [el("span", { "class": "scr-num", text: String(Math.max(d, 0)) })]),
      el("div", { "class": "scr-sub", text: (d === 1 ? "day" : "days") + " until " + TRIP_NAME })
    ]);
  }

  var pos = 0;
  function show() {
    if (!screen) return;
    var pages = rides.length + 1;
    var i = pos % pages;
    var node = i < rides.length ? rideScreen(rides[i]) : countdownScreen();
    screen.replaceChildren(node);
    pos++;
  }

  if (screen) {
    Promise.all(rides.map(fetchRide)).then(function () {
      var failed = rides.every(function (r) { return r.status === "ERROR"; });
      if (failed) {
        var note = document.getElementById("live-note");
        if (note) note.textContent = "The live feed didn't answer just now, so the screen is waiting, same as the real sign would.";
      }
      show();
    });
    setInterval(show, 3500);
    screen.addEventListener("click", show);
  }

  // ---------- Copy blocks ----------
  function copyText(text, btn) {
    var done = function () {
      var old = btn.textContent;
      btn.textContent = "Copied";
      setTimeout(function () { btn.textContent = old; }, 1400);
    };
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(done, function () { fallback(text); done(); });
    } else { fallback(text); done(); }
  }
  function fallback(text) {
    var t = el("textarea", { style: "position:fixed;opacity:0" });
    t.value = text; document.body.appendChild(t); t.select();
    try { document.execCommand("copy"); } catch (e) {}
    t.remove();
  }

  var TRMNL = [
    ["Form Fields", "form-fields.yaml", true],
    ["Polling URL(s)", "polling-url.txt", true],
    ["Markup: Shared tab", "shared.liquid", false],
    ["Markup: Full tab", "full.liquid", false],
    ["Markup: Half Horizontal tab", "half_horizontal.liquid", false],
    ["Markup: Half Vertical tab", "half_vertical.liquid", false],
    ["Markup: Quadrant tab", "quadrant.liquid", false]
  ];
  var holder = document.getElementById("trmnl-files");
  if (holder) {
    TRMNL.forEach(function (f) {
      var pre = el("pre", { text: "Loading..." });
      var btn = el("button", { type: "button", text: "Copy" });
      var head = el(f[2] ? "div" : "summary", { "class": "copy-head" }, [el("span", { text: f[0] }), btn]);
      var box = el(f[2] ? "div" : "details", { "class": "copy" }, [head, pre]);
      holder.appendChild(box);
      var text = "";
      fetch("files/trmnl/" + f[1]).then(function (r) { return r.text(); }).then(function (t) {
        text = t; pre.textContent = t;
      });
      btn.addEventListener("click", function (e) { e.preventDefault(); e.stopPropagation(); copyText(text, btn); });
    });
  }

  // ---------- Ride picker ----------
  var picker = document.getElementById("picker");
  var picked = document.getElementById("picked");
  var chosen = DEFAULTS.map(function (d) { return d[0]; });
  var names = {};
  var shorts = {};

  function renderPicked() {
    picked.replaceChildren();
    if (!chosen.length) { picked.appendChild(el("p", { "class": "empty", text: "Tick some rides above." })); return; }
    picked.appendChild(el("h4", { text: "For the CYD settings page" }));
    var ol = el("ol");
    chosen.forEach(function (id, i) {
      var b = el("button", { type: "button", "class": "mini", text: "Copy ID" });
      b.addEventListener("click", function () { copyText(id, b); });
      ol.appendChild(el("li", null, [
        document.createTextNode("Ride " + (i + 1) + " ID: " + names[id] + " "), b, el("code", { text: id })
      ]));
    });
    picked.appendChild(ol);

    var five = chosen.slice(0, 5);
    var idsLine = five.join(",");
    var labelsLine = five.map(function (id) { return shorts[id] || names[id]; }).join(",");
    picked.appendChild(el("h4", { text: "For the TRMNL form" + (chosen.length > 5 ? " (first five)" : "") }));
    [["Ride IDs", idsLine], ["Ride labels", labelsLine]].forEach(function (row) {
      var b = el("button", { type: "button", "class": "mini", text: "Copy" });
      b.addEventListener("click", function () { copyText(row[1], b); });
      picked.appendChild(el("p", { style: "margin:0 0 12px;font-size:16px" }, [
        el("strong", { text: row[0] }), b, el("code", { style: "display:block;color:var(--paper-2);font-size:13px;word-break:break-all;margin-top:4px", text: row[1] })
      ]));
    });
  }

  if (picker) {
    fetch("rides.json").then(function (r) { return r.json(); }).then(function (parks) {
      picker.replaceChildren();
      parks.forEach(function (park) {
        var group = el("div", null, [el("h4", { text: park.park })]);
        park.rides.forEach(function (ride) {
          names[ride.id] = ride.name;
          shorts[ride.id] = ride.short;
          var box = el("input", { type: "checkbox", value: ride.id });
          box.checked = chosen.indexOf(ride.id) !== -1;
          box.addEventListener("change", function () {
            if (box.checked) {
              if (chosen.length >= 6) { box.checked = false; alert("The sign holds six rides. Untick one first."); return; }
              chosen.push(ride.id);
            } else {
              chosen = chosen.filter(function (x) { return x !== ride.id; });
            }
            renderPicked();
          });
          group.appendChild(el("label", null, [box, el("span", { text: ride.name })]));
        });
        picker.appendChild(group);
      });
      renderPicked();
    });
  }
})();
