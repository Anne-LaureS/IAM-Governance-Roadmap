// AccessRisk : affiche identity-risk.js (produit par accessrisk/Get-IdentityRisk.ps1). Aucun calcul de risque
// ici : la page ne fait que compter, filtrer et présenter ce que le moteur a établi. Tout le texte des données
// est inséré avec textContent.
(function () {
  "use strict";
  var data = window.ACCESSRISK, points = window.ACCESSRISK_HISTORY || [];
  var view = document.getElementById("view");
  if (!data) { view.textContent = "Données absentes : lancer accessrisk/Get-IdentityRisk.ps1."; return; }

  var LEVELS = ["CRITICAL", "HIGH", "MEDIUM", "LOW"];
  var LABEL = { CRITICAL: "Critique", HIGH: "Élevé", MEDIUM: "Modéré", LOW: "Faible" };
  var ids = data.identities;
  var byId = {};
  ids.forEach(function (i) { byId[i.identityId] = i; });
  var filters = { q: "", level: "", factor: "", app: "" };
  // Alertes de détection publiées par CTI Board (dépôt Identity-Threat-Intelligence-Lab). Sans réponse, la
  // fiche s'affiche sans elles : elles ne changent pas le score.
  var CTI = "https://anne-laures.github.io/Identity-Threat-Intelligence-Lab/";
  var alerts = [];
  function alertsOf(i) {
    var names = [i.identityId].concat(i.accounts).map(function (n) { return n.toLowerCase(); });
    return alerts.filter(function (a) { return names.indexOf(String(a.identity).toLowerCase()) >= 0; });
  }

  // Dates ISO au format français ; pas de tiret long à l'affichage (« Risques — Admin » devient « Risques : Admin »).
  function french(text) { return String(text).replace(/(\d{4})-(\d{2})-(\d{2})/g, "$3/$2/$1").split(" — ").join(" : "); }
  function el(tag, attrs, children) {
    var svg = /^(svg|circle|path|text|line|polyline)$/.test(tag);
    var node = svg ? document.createElementNS("http://www.w3.org/2000/svg", tag) : document.createElement(tag);
    Object.keys(attrs || {}).forEach(function (k) {
      // Les textes du moteur portent des dates ISO : elles sont affichées au format français.
      if (k === "text") node.textContent = french(attrs[k]); else node.setAttribute(k, attrs[k]);
    });
    (children || []).forEach(function (c) { if (c) node.appendChild(typeof c === "string" ? document.createTextNode(french(c)) : c); });
    return node;
  }
  function card(title, children, cls) {
    return el("section", { "class": "card" + (cls ? " " + cls : "") }, [title ? el("h2", { text: title }) : null].concat(children));
  }
  function badge(level) { return el("span", { "class": "badge " + level, text: LABEL[level] }); }
  function profile(i) { return "#/identite/" + encodeURIComponent(i.identityId); }
  function link(i) { return el("a", { href: profile(i), text: i.displayName }); }
  function active(i) { return i.factors.filter(function (f) { return f.residualPoints > 0; }); }
  function present(i) { return i.accesses.filter(function (a) { return !a.removed; }); }
  function num(text) { return el("td", { "class": "num", text: String(text) }); }
  function table(head, rows) {
    if (!rows.length) return el("p", { "class": "empty", text: "Aucun résultat." });
    return el("div", { "class": "table" }, [el("table", {}, [
      el("thead", {}, [el("tr", {}, head.map(function (h) { return el("th", { text: h }); }))]),
      el("tbody", {}, rows.map(function (cells) {
        return el("tr", {}, cells.map(function (c) { return c && c.nodeName === "TD" ? c : el("td", {}, [c]); }));
      }))])]);
  }
  function date(iso) { var p = iso.split("-"); return p[2] + "/" + p[1] + "/" + p[0]; }
  function count(list, fn) { return list.filter(fn).length; }
  function unique(list) { return list.filter(function (x, n) { return list.indexOf(x) === n; }); }
  function group(pairs) {   // [[clé, identité]] -> [{key, n}] trié par effectif puis par nom
    var seen = {};
    pairs.forEach(function (p) { (seen[p[0]] = seen[p[0]] || {})[p[1]] = true; });
    return Object.keys(seen).map(function (k) { return { key: k, n: Object.keys(seen[k]).length }; })
      .sort(function (a, b) { return b.n - a.n || a.key.localeCompare(b.key, "fr"); });
  }
  function flat(list, fn) { return [].concat.apply([], list.map(fn)); }
  function bars(list, color) {
    var max = Math.max.apply(null, list.map(function (x) { return x.n; }).concat([1]));
    return el("div", {}, list.map(function (x) {
      return el("div", { "class": "bar" }, [el("span", { text: x.key }),
        el("span", {}, [el("i", { style: "width:" + (100 * x.n / max) + "%" + (color ? ";background:" + color : "") })]),
        el("b", { text: String(x.n) })]);
    }));
  }

  function donut() {
    var total = ids.length, offset = 25;
    var svg = el("svg", { viewBox: "0 0 42 42", role: "img", "aria-label": "Répartition des identités par niveau de risque" });
    LEVELS.forEach(function (l) {
      var share = 100 * data.summary.byLevel[l] / total;
      svg.appendChild(el("circle", { cx: 21, cy: 21, r: 15.9155, fill: "none", stroke: "var(--" + l.toLowerCase() + ")", "stroke-width": 6,
        "stroke-dasharray": share + " " + (100 - share), "stroke-dashoffset": offset }));
      offset -= share;
    });
    svg.appendChild(el("text", { x: 21, y: 21.5, "class": "big", "font-size": 8, text: String(total) }));
    svg.appendChild(el("text", { x: 21, y: 26, "class": "lbl", "font-size": 3.2, text: "identités" }));
    var legend = el("ul", { "class": "legend" }, LEVELS.map(function (l) {
      return el("li", {}, [el("span", {}, [el("span", { "class": "dot", style: "background:var(--" + l.toLowerCase() + ")" }), LABEL[l]]),
        el("b", { text: String(data.summary.byLevel[l]) })]);
    }));
    return el("div", { "class": "donut" }, [svg, legend]);
  }

  // Un relevé par campagne ou par mois fait une tendance ; plusieurs relevés rapprochés n'en font pas. La courbe
  // garde donc le point de départ puis le dernier relevé de chaque mois et ne se trace qu'à partir de deux mois.
  function periods() {
    var last = {};
    points.forEach(function (p) { last[p.asOf] = p; });
    return Object.keys(last).sort().map(function (m) { return last[m]; });
  }

  // La vue globale a déjà la courbe du score dans sa vignette : withScore ne l'ajoute qu'à l'analyse.
  function trend(withScore) {
    var series = [["critical", "Critiques", "var(--critical)"], ["high", "Élevées", "var(--high)"], ["medium", "Modérées", "var(--medium)"], ["revocationsOverdue", "Révocations en retard", "var(--blue-bright)"]];
    if (!points.length) return el("p", { "class": "empty", text: "Aucun relevé." });
    var months = periods(), first = points[0], now = points[points.length - 1];
    // Le tableau « Au départ / Aujourd'hui » reste toujours affiché ; la courbe s'y ajoute dès qu'il y a deux dates de relevé.
    var rows = [["critical", "Critique"], ["high", "Élevé"], ["medium", "Modéré"], ["low", "Faible"], ["revocationsOverdue", "Révocations en retard"]];
    var two = points.length > 1;
    var cell = function (v) { return num(v === undefined ? "-" : String(v).replace(".", ",")); };
    var summary = table(["", "Au départ"].concat(two ? ["Aujourd'hui"] : []), [["averageScore", "Score moyen"]].concat(rows).map(function (r) { return [r[1], cell(first[r[0]])].concat(two ? [cell(now[r[0]])] : []); }));
    var caption = two ? "Au départ : relevé du " + date(first.asOf) + ". Aujourd'hui : relevé du " + date(now.asOf) + "." : "Point de départ, relevé du " + date(first.asOf) + ".";
    if (months.length < 2) {
      return el("div", {}, [summary, el("p", { "class": "empty", text: caption + " La courbe apparaîtra avec un relevé d'une autre date." })]);
    }
    var shown = [first].concat(months);
    var W = 420, H = 170, max = 1;
    shown.forEach(function (p) { series.forEach(function (s) { max = Math.max(max, p[s[0]]); }); });
    var x = function (i) { return 75 + i * (W - 150) / (shown.length - 1); };
    var y = function (v) { return H - 30 - v * (H - 50) / max; };
    var svg = el("svg", { viewBox: "0 0 " + W + " " + H, role: "img", "aria-label": "Évolution par date de relevé" });
    svg.appendChild(el("line", { x1: 20, x2: W - 20, y1: y(0), y2: y(0), stroke: "var(--line)" }));
    shown.forEach(function (p, i) { svg.appendChild(el("text", { x: x(i), y: H - 10, "text-anchor": "middle", "class": "axis", text: i ? date(p.asOf).slice(0, 5) : "Départ" })); });
    series.forEach(function (s) {
      svg.appendChild(el("polyline", { fill: "none", stroke: s[2], "stroke-width": 2.5, points: shown.map(function (p, i) { return x(i) + "," + y(p[s[0]]); }).join(" ") }));
      shown.forEach(function (p, i) {
        svg.appendChild(el("circle", { cx: x(i), cy: y(p[s[0]]), r: 4.5, fill: s[2] }));
        svg.appendChild(el("text", { x: x(i) + 9, y: y(p[s[0]]) + 4, "class": "axis", text: String(p[s[0]]) }));
      });
    });
    return el("div", { "class": "trend" }, [summary, el("p", { "class": "empty", text: caption }), withScore ? scoreCurve(shown) : null, svg,
      el("div", {}, series.map(function (s) { return el("span", { "class": "pill" }, [el("span", { "class": "dot", style: "background:" + s[2] }), s[1]]); })),
      el("p", { "class": "empty", text: "Le départ, puis le dernier relevé de chaque date." }), campaigns()]);
  }

  // Vignette : le score moyen par identité depuis le premier relevé jusqu'au dernier, avec sa courbe.
  function scoreTile() {
    var comma = function (n) { return n.toFixed(1).replace(".", ","); };
    var shown = !points.length ? [] : periods().length > 1 ? [points[0]].concat(periods()) : [points[0]];
    var list = shown.map(function (p) { return p.averageScore; }).filter(function (v) { return v !== undefined; });
    var now = Math.round(ids.reduce(function (sum, i) { return sum + i.residualScore; }, 0) * 100 / Math.max(ids.length, 1)) / 100;
    var start = list.length ? list[0] : now;
    var change = start ? Math.round((now - start) * 100 / start) : 0;
    var box = el("div", { "class": "tile score " + (now <= start ? "t-teal" : "t-red") }, [
      el("b", { text: list.length > 1 ? comma(start) + " → " + comma(now) : comma(now) }),
      el("span", { text: "Évolution du score" })]);
    if (list.length > 1) {
      // Courbe lisible seule : la valeur au-dessus de chaque point et sa date en dessous.
      var dates = shown.filter(function (p) { return p.averageScore !== undefined; }).map(function (p, i, all) { return i === 0 ? "Départ" : i === all.length - 1 ? "Aujourd'hui" : date(p.asOf).slice(0, 5); });
      var W = 340, H = 92, max = Math.max.apply(null, list) || 1;
      var x = function (i) { return 34 + i * (W - 68) / (list.length - 1); };
      var y = function (v) { return H - 24 - v * (H - 44) / max; };
      var svg = el("svg", { viewBox: "0 0 " + W + " " + H, role: "img", "aria-label": "Score moyen depuis le départ", style: "width:100%;max-width:420px;display:block;margin-top:4px" });
      svg.appendChild(el("polyline", { fill: "none", stroke: "var(--tone)", "stroke-width": 2.5, points: list.map(function (v, i) { return x(i) + "," + y(v); }).join(" ") }));
      list.forEach(function (v, i) {
        svg.appendChild(el("circle", { cx: x(i), cy: y(v), r: 4.5, fill: "var(--tone)" }));
        svg.appendChild(el("text", { x: x(i), y: y(v) - 9, "text-anchor": "middle", "class": "axis", text: comma(v) }));
        svg.appendChild(el("text", { x: x(i), y: H - 6, "text-anchor": "middle", "class": "axis", text: dates[i] }));
      });
      box.appendChild(svg);
    }
    box.appendChild(el("small", { text: list.length > 1 ? (change > 0 ? "+" : "") + change + " % depuis le départ (moyenne par identité)" : "moyenne par identité" }));
    return box;
  }

  // Évolution du score moyen, sur son propre axe : des points de score ne se comparent pas à un nombre d'identités.
  function scoreCurve(shown) {
    var list = shown.map(function (p, i) { return { p: p, label: i ? date(p.asOf).slice(0, 5) : "Départ" }; }).filter(function (q) { return q.p.averageScore !== undefined; });
    if (list.length < 2) return el("span");
    var W = 420, H = 110, max = Math.max.apply(null, list.map(function (q) { return q.p.averageScore; })) || 1;
    var x = function (i) { return 75 + i * (W - 150) / (list.length - 1); };
    var y = function (v) { return H - 30 - v * (H - 55) / max; };
    var svg = el("svg", { viewBox: "0 0 " + W + " " + H, role: "img", "aria-label": "Évolution du score moyen" });
    svg.appendChild(el("line", { x1: 20, x2: W - 20, y1: y(0), y2: y(0), stroke: "var(--line)" }));
    svg.appendChild(el("polyline", { fill: "none", stroke: "var(--low)", "stroke-width": 2.5, points: list.map(function (q, i) { return x(i) + "," + y(q.p.averageScore); }).join(" ") }));
    list.forEach(function (q, i) {
      svg.appendChild(el("circle", { cx: x(i), cy: y(q.p.averageScore), r: 4.5, fill: "var(--low)" }));
      svg.appendChild(el("text", { x: x(i), y: y(q.p.averageScore) - 10, "text-anchor": "middle", "class": "axis", text: q.p.averageScore.toFixed(1).replace(".", ",") }));
      svg.appendChild(el("text", { x: x(i), y: H - 10, "text-anchor": "middle", "class": "axis", text: q.label }));
    });
    return el("div", {}, [el("h4", { text: "Évolution du score (moyenne par identité)" }), svg, el("h4", { text: "Identités par niveau" })]);
  }

  // Série des campagnes : un point par campagne, écrit à la clôture et jamais recalculé (mesures/Campaign_Metrics.csv).
  function campaigns() {
    var list = data.campaigns || [];
    if (!list.length) return el("span");
    return el("div", { "class": "trend" }, [
      el("h4", { text: "Série des campagnes" }),
      table([""].concat(list.map(function (c) { return c.campaign.replace("campagne-", "Campagne "); })), [
        ["Date"].concat(list.map(function (c) { return date(c.asOf); })),
        ["Lignes décidées"].concat(list.map(function (c) { return String(c.decided) + " / " + String(c.lines); })),
        ["Taux de traitement"].concat(list.map(function (c) { return c.treatmentRate.toLocaleString("fr-FR") + " %"; })),
        ["Score de risque (somme)"].concat(list.map(function (c) { return String(c.riskScoreTotal); })),
        ["Cumuls SoD (dont Critique)"].concat(list.map(function (c) { return String(c.sodViolations) + " (" + String(c.sodCritical) + ")"; })),
        ["Scellée"].concat(list.map(function (c) { return c.sealed ? "oui" : "non"; }))]),
      el("p", { "class": "empty", text: "Un point par campagne close, jamais recalculé ensuite." })]);
  }

  function ranking(list) {
    return table(["#", "Identité", "Score", "Niveau", "Facteurs"], list.map(function (i) {
      return [String(i.rank), link(i), num(i.residualScore), badge(i.level),
        active(i).map(function (f) { return f.label; }).join(", ") || "Aucun"];
    }));
  }

  var views = {
    vue: function () {
      var s = data.summary;
      var withSod = count(ids, function (i) { return active(i).some(function (f) { return f.type === "SOD"; }); });
      var critical = ids.filter(function (i) { return i.level === "CRITICAL"; });
      var tile = function (cls, value, label, detail) {
        return el("div", { "class": "tile " + cls }, [el("b", { text: String(value) }), el("span", { text: label }), el("small", { text: detail })]);
      };
      return [
        el("h1", { text: "Bonjour Anne-Laure," }),
        el("p", { "class": "sub", text: "Risque lié aux identités et aux habilitations du lab, annuaire relevé le " + date(data.asOf) + "." }),
        el("p", { "class": "empty", text: "Le score d'une identité additionne ses facteurs de risque : critique à partir de " + data.model.thresholds.CRITICAL + ", élevé à partir de " + data.model.thresholds.HIGH + ", modéré à partir de " + data.model.thresholds.MEDIUM + ". Les alertes de CTI Board s'affichent sur la fiche sans le modifier." }),
        el("div", { "class": "grid kpis" }, [
          scoreTile(),
          tile("t-blue", s.identities, "Identités analysées", s.toReview + " absentes du référentiel RH, à revoir"),
          tile("t-red", s.byLevel.CRITICAL + s.byLevel.HIGH, "Identités à risque élevé ou critique", s.privilegedAtRisk + " avec un rôle d'administration"),
          tile("t-amber", s.sodOpen === undefined ? s.sodViolations : s.sodOpen, "Cumuls SoD encore présents", s.sodOpen === undefined ? withSod + " identités encore concernées" : withSod + " identités concernées · " + (s.sodViolations - s.sodOpen) + " levés sur " + s.sodViolations + " relevés"),
          tile("t-teal", s.revocationsOverdue, "Révocations hors délai", "décidées, toujours présentes dans l'annuaire")]),
        el("p", { "class": "note", style: "margin:16px 0", text: s.delaysOverdue
          ? s.delaysOverdue + (s.delaysOverdue > 1 ? " identités au-delà de leur" : " identité au-delà de son") + " délai de traitement : à remonter au RSSI."
          : "Aucun délai de traitement dépassé au relevé du " + date(data.asOf) + "." }),
        el("div", { "class": "grid cols-3" }, [
          card("Répartition des risques", [donut()]),
          card("Évolution du risque", [trend()]),
          card(!critical.length ? "Aucune identité critique" : critical.length + (critical.length > 1 ? " identités critiques" : " identité critique"), critical.map(function (i) {
            return el("a", { "class": "item", href: profile(i) }, [el("b", { text: i.displayName }), el("small", { text: i.override || i.summary })]);
          }), "alerts")]),
        card("Priorités de traitement", [ranking(ids.slice(0, 8)), el("p", {}, [el("a", { href: "#/identites", text: "Voir les " + ids.length + " identités →" })])])
      ];
    },

    identites: function () {
      var apps = unique(flat(ids, function (i) { return present(i).map(function (a) { return a.application; }); })).sort();
      var factorTypes = {};
      ids.forEach(function (i) { active(i).forEach(function (f) { factorTypes[f.type] = f.label; }); });
      var out = el("div", {});
      function refresh() {
        var q = filters.q.toLowerCase();
        var list = ids.filter(function (i) {
          return (!filters.level || i.level === filters.level) &&
            (!filters.factor || active(i).some(function (f) { return f.type === filters.factor; })) &&
            (!filters.app || present(i).some(function (a) { return a.application === filters.app; })) &&
            (!q || [i.displayName, i.identityId].concat(i.accounts, present(i).map(function (a) { return a.application + " " + a.role; })).join(" ").toLowerCase().indexOf(q) >= 0);
        });
        out.textContent = "";
        out.appendChild(el("p", { "class": "sub", text: list.length + (list.length > 1 ? " identités" : " identité") }));
        out.appendChild(table(["#", "Identité", "Score", "Niveau", "Facteurs", "Applications"], list.map(function (i) {
          var names = unique(present(i).map(function (a) { return a.application; })).sort();
          return [String(i.rank), link(i), num(i.residualScore), badge(i.level), String(active(i).length),
            names.slice(0, 4).join(", ") + (names.length > 4 ? "…" : "") || "Aucune"];
        })));
      }
      function select(key, label, options) {
        var node = el("select", { "aria-label": label }, [el("option", { value: "", text: label })].concat(options.map(function (o) { return el("option", { value: o[0], text: o[1] }); })));
        node.value = filters[key];
        node.addEventListener("change", function () { filters[key] = node.value; refresh(); });
        return node;
      }
      refresh();
      return [el("h1", { text: "Identités" }), el("p", { "class": "sub", text: "Classées par niveau, puis par score résiduel." }),
        card(null, [el("div", { "class": "filters" }, [
          select("level", "Tous les niveaux", LEVELS.map(function (l) { return [l, LABEL[l]]; })),
          select("factor", "Tous les facteurs", Object.keys(factorTypes).map(function (k) { return [k, factorTypes[k]]; })),
          select("app", "Toutes les applications", apps.map(function (a) { return [a, a]; }))]), out])];
    },

    identite: function (id) {
      var i = byId[id];
      if (!i) return [el("h1", { text: "Identité inconnue" }), el("p", {}, [el("a", { href: "#/identites", text: "← Retour à la liste" })])];
      var share = 100 * i.residualScore / Math.max(14, i.inherentScore);
      var gauge = el("svg", { viewBox: "0 0 42 42", role: "img", "aria-label": "Score résiduel " + i.residualScore }, [
        el("circle", { cx: 21, cy: 21, r: 15.9155, fill: "none", stroke: "var(--line)", "stroke-width": 4 }),
        el("circle", { cx: 21, cy: 21, r: 15.9155, fill: "none", stroke: "var(--" + i.level.toLowerCase() + ")", "stroke-width": 4,
          "stroke-dasharray": share + " " + (100 - share), "stroke-dashoffset": 25 }),
        el("text", { x: 21, y: 23, "class": "big", "font-size": 11, text: String(i.residualScore) }),
        el("text", { x: 21, y: 29, "class": "lbl", "font-size": 3.4, text: "points" })]);
      var initials = i.displayName.split(/[\s-]+/).map(function (w) { return w.charAt(0); }).join("").slice(0, 2).toUpperCase();
      var context = [i.accounts.join(", "), i.department, i.status === "Left" ? "a quitté l'entreprise" : "",
        i.matching === "a_revoir" ? "absent du référentiel RH" : ""].filter(Boolean).join(" · ");
      var t = data.model.thresholds;
      return [
        el("p", {}, [el("a", { href: "#/identites", text: "← Identités" })]),
        card(null, [el("div", { "class": "profile-head" }, [el("span", { "class": "avatar", text: initials }),
          el("div", {}, [el("h1", { text: i.displayName }), el("div", { "class": "sub", style: "margin:0", text: context })]),
          badge(i.level)]),
          i.override ? el("p", { "class": "note", text: i.override }) : null]),
        alertsOf(i).length ? el("div", { style: "margin-top:16px" }, [card("Alertes de détection (CTI Board)", [
          table(["Priorité", "Règle Wazuh", "Alerte"], alertsOf(i).map(function (a) { return [num(a.score), a.rule, a.description]; })),
          el("p", { "class": "empty" }, ["Ces alertes ne changent pas le score ci-dessous. ",
            el("a", { href: CTI + "app.html#/alertes", text: "Les traiter dans CTI Board ↗" })])])]) : null,
        el("div", { "class": "grid half", style: "margin-top:16px" }, [
          card("Score", [el("div", { "class": "gauge" }, [gauge, el("div", {}, [
            el("p", {}, ["Risque inhérent : ", el("b", { text: i.inherentScore + " points " }), badge(i.inherentLevel)]),
            el("p", {}, ["Risque résiduel : ", el("b", { text: i.residualScore + " points " }), badge(i.level)]),
            i.dueDate ? el("p", {}, ["À traiter avant le ", el("b", { text: date(i.dueDate) }), " · décide : " + i.decider + " ",
              i.delayOverdue ? el("span", { "class": "pill late", text: "Délai dépassé" }) : null]) : null,
            el("p", { "class": "empty", text: "Critique à partir de " + t.CRITICAL + ", élevé à partir de " + t.HIGH + ", modéré à partir de " + t.MEDIUM + "." })])])]),
          card("Que faire", [i.recommendations.length
            ? el("ol", { "class": "reco" }, i.recommendations.map(function (r) { return el("li", { text: r }); }))
            : el("p", { "class": "empty", text: "Aucune action recommandée." })])]),
        card("Pourquoi ce score", [table(["Facteur", "Points", "Résiduel", "Détail", "Source"], i.factors.map(function (f) {
          return [f.label, num("+" + f.points), num("+" + f.residualPoints), f.detail, f.sources.join(", ")];
        }))]),
        i.exceptions.length ? el("div", { style: "margin-top:16px" }, [card("Dérogations", [table(["Règle", "État", "Effet", "Contrôle compensatoire"], i.exceptions.map(function (x) {
          return [x.rule, x.state, x.effect, x.compensatingControl || "-"];
        }))])]) : null,
        el("div", { style: "margin-top:16px" }, [card("Accès", [table(["Application", "Rôle", "Criticité", "État"], i.accesses.map(function (a) {
          var state = a.removed ? el("span", { "class": "pill gone", text: a.revocationVerified ? "Révocation vérifiée" : "Retiré" })
            : a.revocationOverdue ? el("span", { "class": "pill late", text: "Révocation hors délai" })
            : el("span", { "class": "pill", text: "Actif" });
          return [a.application, a.role, a.criticality, state];
        }))])])
      ];
    },

    analyse: function () {
      var factors = group(flat(ids, function (i) { return active(i).map(function (f) { return [f.label, i.identityId]; }); }));
      var apps = group(flat(ids.filter(function (i) { return i.level === "CRITICAL" || i.level === "HIGH"; }), function (i) {
        return present(i).map(function (a) { return [a.application, i.identityId]; });
      }));
      var rows = ["Très élevé", "Élevé", "Non sensible"], cols = ["0", "1", "2", "3 et plus"];
      var cells = {};
      ids.forEach(function (i) {
        var here = present(i).map(function (a) { return a.criticality; });
        var top = rows.filter(function (r) { return here.indexOf(r) >= 0; })[0];
        if (!top) return;
        var n = Math.min(3, count(active(i), function (f) { return f.type !== "APP_CRITICALITY"; }));
        cells[top + n] = (cells[top + n] || 0) + 1;
      });
      var tone = function (r, c) { var w = (2 - r) + c; return w >= 5 ? "CRITICAL" : w >= 4 ? "HIGH" : w >= 2 ? "MEDIUM" : "LOW"; };
      var matrix = el("div", { "class": "table" }, [el("table", { "class": "matrix" }, [
        el("thead", {}, [el("tr", {}, [el("th", { text: "Criticité la plus haute des accès" })].concat(cols.map(function (c) { return el("th", { text: c }); })))]),
        el("tbody", {}, rows.map(function (r, ri) {
          return el("tr", {}, [el("th", { text: r })].concat(cols.map(function (c, ci) {
            return el("td", {}, [el("span", { "class": tone(ri, ci), text: String(cells[r + ci] || 0) })]);
          })));
        }))])]);
      var quality = group(ids.map(function (i) { return [i.matching === "a_revoir" ? "À revoir" : "Rattachées au référentiel", i.identityId]; }));
      return [el("h1", { text: "Analyse des risques" }), el("p", { "class": "sub", text: "Ce qui pèse le plus et où." }),
        el("div", { "class": "grid half" }, [
          card("Facteurs dominants (identités concernées)", [bars(factors)]),
          card("Applications des identités à risque élevé ou critique", [apps.length ? bars(apps.slice(0, 10), "var(--high)") : el("p", { "class": "empty", text: "Aucune identité à ce niveau." })])]),
        el("div", { "class": "grid cols-2" }, [
          card("Criticité × nombre d'autres facteurs", [matrix, el("p", { "class": "empty", text: "Nombre d'identités. Le lab ne mesure aucune probabilité : la matrice croise des faits." })]),
          card("Qualité du rapprochement", [bars(quality, "var(--teal)")])]),
        card("Évolution", [trend(true)])];
    },

    remediation: function () {
      var actions = [];
      ids.filter(function (i) { return i.level !== "LOW" || i.delayOverdue; }).forEach(function (i) {
        // Relecteur : celui de la révocation en retard s'il y en a une, sinon les relecteurs de campagne des accès encore présents.
        var overdue = unique(i.accesses.filter(function (a) { return a.revocationOverdue && a.reviewer; }).map(function (a) { return a.reviewer; }));
        var current = unique(present(i).filter(function (a) { return a.reviewer; }).map(function (a) { return a.reviewer; }));
        var who = overdue.length ? overdue : current;
        var late = i.factors.some(function (f) { return f.type === "REVOCATION_OVERDUE"; });
        i.recommendations.slice(0, 2).forEach(function (r, n) {
          actions.push({ identity: i, text: r, who: who.length ? who.join(", ") : "Aucun accès en campagne", late: n === 0 && late });
        });
      });
      return [el("h1", { text: "Remédiation" }),
        el("p", { "class": "sub", text: "Deux premières actions par identité modérée ou plus, ou hors délai, dans l'ordre du classement. Le risque est réévalué au relevé suivant." }),
        card(null, [table(["Priorité", "Identité", "Niveau", "Action", "Décideur", "Relecteur", "Échéance", "Statut"], actions.map(function (a) {
          var status = "À traiter";
          if (a.identity.delayOverdue) status = "Délai dépassé";
          if (a.late) status = "Révocation en retard";
          return [String(a.identity.rank), link(a.identity), badge(a.identity.level), a.text, a.identity.decider, a.who, a.identity.dueDate ? date(a.identity.dueDate) : "-",
            el("span", { "class": "pill" + (a.late || a.identity.delayOverdue ? " late" : ""), text: status })];
        }))])];
    }
  };

  function show() {
    var parts = location.hash.replace(/^#\//, "").split("/");
    var name = views[parts[0]] ? parts[0] : "vue";
    view.textContent = "";
    views[name](decodeURIComponent(parts[1] || "")).forEach(function (n) { if (n) view.appendChild(n); });
    Array.prototype.forEach.call(document.querySelectorAll("#nav a[data-view]"), function (a) {
      if (a.getAttribute("data-view") === (name === "identite" ? "identites" : name)) a.setAttribute("aria-current", "page");
      else a.removeAttribute("aria-current");
    });
    window.scrollTo(0, 0);
  }

  var root = document.documentElement;
  function stored() { try { return localStorage.getItem("accessrisk-theme-v2"); } catch (e) { return null; } }
  root.setAttribute("data-theme", stored() || "dark");
  document.getElementById("theme").addEventListener("click", function () {
    var next = root.getAttribute("data-theme") === "dark" ? "light" : "dark";
    root.setAttribute("data-theme", next);
    try { localStorage.setItem("accessrisk-theme-v2", next); } catch (e) { /* stockage indisponible */ }
  });
  document.getElementById("search").addEventListener("submit", function (e) { e.preventDefault(); });
  document.getElementById("q").addEventListener("input", function () {
    filters.q = this.value;
    if (location.hash.indexOf("#/identites") === 0) show(); else location.hash = "#/identites";
  });
  window.addEventListener("hashchange", show);
  show();
  if (window.fetch) {
    fetch(CTI + "data/cti-alerts.json")
      .then(function (r) { return r.ok ? r.json() : []; })
      .then(function (list) {
        alerts = Array.isArray(list) ? list : [];
        if (location.hash.indexOf("#/identite/") === 0) show();
      })
      .catch(function () { /* hors ligne : la fiche reste complète sans les alertes */ });
  }
})();
