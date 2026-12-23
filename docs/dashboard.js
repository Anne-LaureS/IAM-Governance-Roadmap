(function () {
  "use strict";

  var M = window.RISK_METRICS;
  if (!M) {
    document.getElementById("scope-line").textContent = "Indicateurs introuvables (data/risk-metrics.js).";
    return;
  }

  var nf = new Intl.NumberFormat("fr-FR");
  function n(v) { return nf.format(v); }
  function pct(v) { return new Intl.NumberFormat("fr-FR", { maximumFractionDigits: 1 }).format(v) + " %"; }
  // Date ISO (2026-12-19) affichée au format français (19/12/2026).
  function dmy(iso) { return iso.split("-").reverse().join("/"); }
  // Nombre suivi du nom accordé : 0 et 1 au singulier, comme en français.
  function plural(v, one, many) { return n(v) + " " + (Math.abs(v) <= 1 ? one : many); }
  // Dates ISO dans un texte (2027-03-31, 2026-11-28 18:00) écrites au format français.
  function frDates(t) { return String(t == null ? "" : t).replace(/(\d{4})-(\d{2})-(\d{2})/g, "$3/$2/$1"); }
  // Pas de tiret long à l'affichage : « ITSM — Déploiement » devient « ITSM : Déploiement ».
  function noDash(t) { return String(t == null ? "" : t).split(" — ").join(" : "); }
  function byId(id) { return document.getElementById(id); }
  function show(id) { byId(id).hidden = false; }

  function el(tag, attrs, children) {
    var node = document.createElement(tag);
    Object.keys(attrs || {}).forEach(function (key) {
      if (key === "text") node.textContent = attrs[key];
      else if (key === "class") node.className = attrs[key];
      else node.setAttribute(key, attrs[key]);
    });
    (children || []).forEach(function (c) { node.appendChild(c); });
    return node;
  }

  function svg(tag, attrs) {
    var node = document.createElementNS("http://www.w3.org/2000/svg", tag);
    Object.keys(attrs || {}).forEach(function (key) { node.setAttribute(key, attrs[key]); });
    return node;
  }

  // Le tableau est créé ici, dans son conteneur : la page ne contient pas de tableau vide sans en-têtes.
  function newTable(containerId) {
    var tbl = el("table");
    byId(containerId).appendChild(tbl);
    return tbl;
  }

  var k = M.kpis, s = M.scope;
  // Les violations sont-elles qualifiées (niveau, statut, échéance) ? Faux pour un ancien jeu de données.
  var qualified = !!(M.sod?.byLevel && M.sod.violations.some(function (v) { return v.level; }));
  var asOf = M.asOf ? dmy(M.asOf) : "";
  var verification = M.remediation.verification;
  var critCls = { "Très élevé": "lvl-high", "Élevé": "lvl-mid", "Non sensible": "lvl-low" };

  /* ---------- barres ---------- */
  function bars(container, items, labelKey) {
    var max = Math.max.apply(null, items.map(function (i) { return i.count; }).concat([1]));
    items.forEach(function (it) {
      var fill = el("div", { class: "bar-fill" + (it.cls ? " " + it.cls : "") });
      fill.style.width = (100 * it.count / max) + "%";
      container.appendChild(el("div", { class: "bar" }, [
        el("span", { class: "bar-label", text: it[labelKey] }),
        el("div", { class: "bar-track" }, [fill]),
        el("span", { class: "bar-value", text: n(it.count) })
      ]));
    });
  }

  /* ---------- tables filtrables ---------- */
  // Une cellule est un texte, ou { text, cls } pour la mettre en évidence.
  function isStyled(c) { return c?.text !== undefined; }
  function cellText(c) { return isStyled(c) ? c.text : c; }
  function cellNode(c) { return isStyled(c) && c.cls ? el("td", { text: c.text, class: c.cls }) : el("td", { text: cellText(c) }); }

  function table(id, headers, data, cells, filterId) {
    var tbl = newTable(id);
    tbl.appendChild(el("thead", null, [el("tr", null, headers.map(function (h) { return el("th", { text: h }); }))]));
    var body = el("tbody");
    tbl.appendChild(body);
    function render(q) {
      body.textContent = "";
      var needle = (q || "").trim().toLowerCase();
      data.forEach(function (row) {
        var cs = cells(row);
        if (needle && !cs.map(cellText).join(" ").toLowerCase().includes(needle)) return;
        body.appendChild(el("tr", null, cs.map(cellNode)));
      });
    }
    render("");
    if (filterId) byId(filterId).addEventListener("input", function (e) { render(e.target.value); });
  }

  /* ---------- en-tête ---------- */
  function renderHeader() {
    var at = s.atReleve;
    var txt = "Périmètre : " + n(s.applications) + " applications, " + n(s.roles) + " rôles. Personnes : " + n(s.people) +
      " au départ (dont " + n(s.privilegedPeople) + " avec un rôle Admin)";
    if (at) txt += " ; au relevé du " + dmy(at.date) + ", " + n(at.people) + " ont encore au moins un accès, dont " + n(at.privilegedPeople) + " avec un rôle Admin";
    txt += ". " + (M.campaign.closed ? "Campagne close" : "Campagne") + " au " + asOf +
      (verification ? ", révocations contrôlées dans l'annuaire le " + dmy(verification.verifiedOn) : "") + ".";
    byId("scope-line").textContent = txt;
  }

  function statusCount(vf, status) {
    var st = vf ? vf.byStatus.find(function (x) { return x.status === status; }) : null;
    return st ? st.count : 0;
  }

  /* ---------- KPI ---------- */
  function kpiSod() {
    var sub = plural(k.sodPeople, "personne concernée", "personnes concernées");
    if (qualified) sub += k.sodCritical ? ", dont " + n(k.sodCritical) + " en Critique" : ", aucune violation Critique";
    if (k.sodTracked > k.sodViolations) sub += " ; " + n(k.sodTracked - k.sodViolations) + " levées sur " + n(k.sodTracked) + " relevées";
    return { tone: "amber", label: "Violations SoD en cours", value: n(k.sodViolations), sub: sub };
  }

  function kpiSodOverdue() {
    if (!qualified) return null;
    return { tone: "amber", label: "SoD hors délai", value: n(k.sodOverdue),
      sub: "au " + asOf + ". Sans échéance : " + plural(k.sodPending, "cumul sur une règle à valider", "cumuls sur des règles à valider") +
        ", " + plural(k.exceptionsActive, "dérogation active", "dérogations actives") + " ; " +
        (k.exceptionsExpired ? plural(k.exceptionsExpired, "dérogation expirée", "dérogations expirées") : "aucune dérogation expirée") };
  }

  function kpiAccounts() {
    var sub = plural(k.riskFindings, "constat", "constats") + " (dormants, orphelins, leavers actifs)";
    if (M.accounts.asOf) {
      var treated = k.riskAccountsFound - k.riskAccounts;
      var open = k.riskAccounts > 1 ? "encore ouverts" : "encore ouvert";
      var done = treated > 1 ? " traités (désactivés et sans accès)" : " traité (désactivé et sans accès)";
      sub = open + " au relevé du " + dmy(M.accounts.asOf) + " ; " + plural(k.riskAccountsFound, "compte signalé", "comptes signalés") +
        " au départ, " + n(treated) + done;
    }
    return { tone: "red", label: "Comptes à risque", value: n(k.riskAccounts), sub: sub };
  }

  function kpiAlibi() {
    var sub = n(k.alibiEmpty) + " vides, " + n(k.alibiNearEmpty) + " quasi-vides" + (M.alibiAsOf ? " au relevé du " + dmy(M.alibiAsOf) : "");
    if (k.alibiByRevocation) sub += " ; dont " + n(k.alibiByRevocation) + " vidés ou réduits par les révocations";
    return { tone: "blue", label: "Rôles alibi", value: n(k.alibiRoles), sub: sub };
  }

  function kpiRevocations() {
    var sub = "issues de la campagne de recertification";
    if (verification) {
      sub = n(verification.verified) + " constatées dans l'annuaire le " + dmy(verification.verifiedOn) + ", " +
        n(statusCount(verification, "En attente")) + " en attente, " + (verification.failed ? plural(verification.failed, "échec", "échecs") : "aucun échec");
    }
    return { tone: "teal", label: "Révocations de la campagne", value: n(k.revocations), sub: sub };
  }

  function kpiNaming() {
    var nm = M.roleModel?.naming;
    if (!nm) return null;
    return { tone: "blue", label: "Rôles bien nommés", value: pct(k.namingRate),
      sub: n(nm.compliant) + " sur " + n(nm.total) + " rôles du modèle ; " + plural(nm.issues.length, "écart", "écarts") };
  }

  function kpiLeavers() {
    var lv = M.leavers;
    if (!lv?.measured) return null;
    return { tone: "teal", label: "Départs traités sous 24 h", value: n(lv.withinSla) + " / " + n(lv.measured),
      sub: "délai moyen " + n(lv.avgDelay) + " h, maximum " + n(lv.maxDelay) + " h" };
  }

  function kpiMfa() {
    if (!M.mfa?.checked) return null;
    return { tone: "blue", label: "MFA conforme à la criticité", value: n(M.mfa.compliant) + " / " + n(M.mfa.checked),
      sub: "applications Okta ; 2 facteurs exigés si Très élevé ou Élevé" };
  }

  function kpiPrivileged() {
    if (!M.privileged) return null;
    return { tone: "red", label: "Admin sur compte nominatif", value: n(k.privilegedNominative),
      sub: "sur " + n(M.privileged.withRoles) + " comptes avec un rôle Admin ; " + n(M.privileged.dedicated) + " comptes dédiés" };
  }

  function kpiNhi() {
    var nh = M.nhi;
    if (!nh) return null;
    var disabled = nh.disabled ? ", " + n(nh.disabled) + " désactivées" : "";
    return { tone: "amber", label: "Identités non humaines conformes", value: n(nh.compliant) + " / " + n(nh.total),
      sub: n(nh.high) + " à risque élevé" + disabled + " ; comptes de service et de test, jetons et applications Okta" };
  }

  function kpiCampaign() {
    var hp = (M.campaign.review?.byPriority || []).find(function (p) { return p.priority === "Haute"; });
    var high = hp ? " ; priorité Haute : " + n(hp.decided) + " sur " + n(hp.count) : "";
    return { tone: "teal", label: "Campagne décidée", value: pct(k.decidedPercent),
      sub: n(M.campaign.approved + M.campaign.revoked) + " lignes sur " + n(k.campaignLines) + high };
  }

  function renderKpis() {
    var defs = [
      kpiSod(),
      kpiSodOverdue(),
      kpiAccounts(),
      kpiAlibi(),
      kpiRevocations(),
      kpiNaming(),
      kpiLeavers(),
      kpiMfa(),
      kpiPrivileged(),
      kpiNhi(),
      kpiCampaign()
    ];
    var kpis = byId("kpis");
    defs.forEach(function (d) {
      if (!d) return;
      kpis.appendChild(el("div", { class: "kpi t-" + d.tone }, [
        el("div", { class: "label", text: d.label }),
        el("div", { class: "value", text: d.value }),
        el("div", { class: "sub", text: d.sub })
      ]));
    });
  }

  /* ---------- comparaison des instantanés ---------- */
  // Valeur recalculée a posteriori (outils actuels sur les données de l'époque) : astérisque,
  // source en infobulle. Valeur absente : la raison, quand elle est connue.
  function compareCell(h, key) {
    var v = h[key];
    if (v == null) return el("td", { class: "num muted", text: h.unavailable?.[key] || "non mesuré" });
    var note = h.recomputed?.[key];
    var td = el("td", { class: "num", text: n(v) + (note ? " *" : "") });
    if (note) td.title = note;
    return td;
  }

  function renderCompare() {
    var cmp = newTable("compare");
    var hist = M.history || [];
    var rows = [
      ["Applications auditées", "applications"],
      ["Personnes distinctes", "people"],
      ["Violations SoD", "sodViolations"],
      ["dont Critique", "sodCritical"],
      ["SoD hors délai", "sodOverdue"],
      ["Rôles conformes au nommage (%)", "namingRate"],
      ["Rôle Admin sur compte nominatif", "privilegedNominative"],
      ["Départs traités sous 24 h (%)", "leaversSlaRate"],
      ["Applications Okta avec MFA conforme (%)", "mfaRate"],
      ["Candidats rôles alibi", "alibiRoles"],
      ["Lignes de la campagne", "campaignLines"],
      ["Révocations produites", "revocations"],
      ["Comptes à risque", "riskAccounts"]
    ];
    var thead = el("tr", null, [el("th", { text: "Indicateur" })]);
    hist.forEach(function (h) {
      thead.appendChild(el("th", { class: "num", text: h.label + " (" + dmy(h.date) + ")" }));
    });
    cmp.appendChild(el("thead", null, [thead]));
    var tbody = el("tbody");
    rows.forEach(function (r) {
      var tr = el("tr", null, [el("td", { text: r[0] })]);
      hist.forEach(function (h) { tr.appendChild(compareCell(h, r[1])); });
      tbody.appendChild(tr);
    });
    cmp.appendChild(tbody);
  }

  /* ---------- série des campagnes (un point par campagne close) ---------- */
  function renderSeries() {
    var series = M.campaignSeries || [];
    if (!series.length) return;
    show("series-block");
    var st = newTable("series-table");
    var sh = el("tr", null, [el("th", { text: "Campagne" })]);
    series.forEach(function (p) { sh.appendChild(el("th", { class: "num", text: p.campaign.replace("campagne-", "Campagne ") + " (" + dmy(p.asOf) + ")" })); });
    st.appendChild(el("thead", null, [sh]));
    var sb = el("tbody");
    [["Lignes à revoir", function (p) { return n(p.lines); }],
     ["Lignes décidées", function (p) { return n(p.decided); }],
     ["Taux de traitement", function (p) { return n(p.treatmentRate) + " %"; }],
     ["Révocations décidées", function (p) { return n(p.revoked); }],
     ["Score de risque (somme)", function (p) { return n(p.riskScoreTotal); }],
     ["Cumuls SoD (dont Critique)", function (p) { return n(p.sodViolations) + " (" + n(p.sodCritical) + ")"; }],
     ["Scellée", function (p) { return p.sealed ? "oui" : "non"; }],
     ["Événement", function (p) { return p.event || "-"; }]].forEach(function (r) {
      var tr = el("tr", null, [el("td", { text: r[0] })]);
      series.forEach(function (p) { tr.appendChild(el("td", { class: "num", text: r[1](p) })); });
      sb.appendChild(tr);
    });
    st.appendChild(sb);
  }

  /* ---------- donut de la campagne ---------- */
  function renderCampaign() {
    var c = M.campaign;
    var total = c.approved + c.revoked + c.untreated;
    var segs = [
      { label: "Approuvé", icon: "✓", n: c.approved, color: "var(--good)" },
      { label: "Révoqué", icon: "✕", n: c.revoked, color: "var(--bad)" },
      { label: "Non traité", icon: "…", n: c.untreated, color: "var(--warn)" }
    ];
    var R = 62, CIRC = 2 * Math.PI * R;
    var chart = svg("svg", { viewBox: "0 0 180 180", role: "img",
      "aria-label": "Campagne : " + segs.map(function (x) { return x.n + " " + x.label.toLowerCase(); }).join(", ") });
    chart.appendChild(svg("circle", { cx: 90, cy: 90, r: R, fill: "none", stroke: "var(--line)", "stroke-width": 22 }));
    var offset = 0;
    segs.forEach(function (sg) {
      if (!sg.n) return;
      var len = CIRC * sg.n / total;
      var dash = Math.max(len - 2, 0);
      chart.appendChild(svg("circle", {
        cx: 90, cy: 90, r: R, fill: "none", stroke: sg.color, "stroke-width": 22,
        "stroke-dasharray": dash + " " + (CIRC - dash),
        "stroke-dashoffset": -offset, transform: "rotate(-90 90 90)"
      }));
      offset += len;
    });
    var t1 = svg("text", { x: 90, y: 92, "text-anchor": "middle", class: "donut-total" }); t1.textContent = n(total);
    var t2 = svg("text", { x: 90, y: 110, "text-anchor": "middle", class: "donut-sub" }); t2.textContent = "lignes";
    chart.appendChild(t1); chart.appendChild(t2);
    byId("donut").appendChild(chart);

    var legend = byId("campaign-legend");
    segs.forEach(function (sg) {
      var sw = el("span", { class: "swatch" }); sw.style.background = sg.color;
      legend.appendChild(el("li", null, [
        sw,
        el("span", { text: sg.icon + " " + sg.label }),
        el("span", { class: "n", text: n(sg.n) + " (" + pct(100 * sg.n / total) + ")" })
      ]));
    });
    var rv = c.review || {};
    var rule = rv.defaultRevocations != null
      ? " : " + plural(rv.defaultRevocations, "révocation par défaut", "révocations par défaut") + " (Très élevé, rôle Admin ou priorité Haute) et " + plural(rv.escalations, "escalade", "escalades")
      : "";
    byId("campaign-hint").textContent = c.closed
      ? "Campagne close : " + plural(c.approved + c.revoked, "ligne décidée", "lignes décidées") + " par les responsables (" +
        plural(c.approved, "approuvée", "approuvées") + ", " + plural(c.revoked, "révoquée", "révoquées") + "). " +
        "Les " + n(c.untreated) + " lignes non traitées ont suivi la règle de clôture" + rule + "."
      : "Campagne en cours : les lignes non traitées attendent la décision des propriétaires d'accès. À la clôture, elles suivront la règle de clôture" + rule + ".";
  }

  /* ---------- campagne par criticité ---------- */
  function renderCampaignCriticality() {
    var byCrit = M.campaign.byCriticality || [];
    if (!byCrit.length) return;
    bars(byId("campaign-crit-bars"), byCrit.map(function (c) {
      return { label: c.criticality + " : revue " + (c.frequency || "").toLowerCase(), count: c.count, cls: critCls[c.criticality] };
    }), "label");
    show("campaign-crit-block");
  }

  /* ---------- campagne par priorité de risque ---------- */
  function microHint(rv) {
    var txt = "Revue au fil de l'eau : " + plural(rv.microCertLines, "accès de mover", "accès de movers") + " en micro-certification" +
      (rv.microCertDue ? " (échéance " + dmy(rv.microCertDue) + ")" : "");
    var left = Math.max(0, rv.microCertPending - (rv.microCertRevoked || 0));
    if (rv.microCertRevoked) {
      var gone = n(rv.microCertRevoked) + " retirés";
      if (rv.microCertRevoked === rv.microCertLines) gone = rv.microCertLines > 1 ? "tous retirés" : "retiré";
      txt += " : " + gone + " depuis par une révocation constatée dans l'annuaire";
      txt += left ? ", " + n(left) + " encore à décider." : ", plus rien à décider.";
    } else {
      txt += ", " + n(rv.microCertPending) + " à décider (5 jours après le mouvement).";
    }
    return txt;
  }

  function reviewHint(rv) {
    var txt = plural(rv.reviewers, "reviewer", "reviewers") + " ; " + plural(rv.selfReviewAvoided, "ligne confiée", "lignes confiées") +
      " au suppléant pour éviter une auto-revue. ";
    if (rv.qualityFindings != null) {
      var findings = rv.qualityByType.map(function (q) { return q.finding + " : " + n(q.count); }).join(", ");
      txt += "Qualité de la revue : " + (rv.qualityFindings ? plural(rv.qualityFindings, "constat", "constats") + " (" + findings + "). " : "aucun constat. ");
    }
    if (rv.microCertLines != null) txt += microHint(rv);
    return txt;
  }

  function renderReview() {
    var rv = M.campaign.review;
    if (!rv?.byPriority?.length) return;
    var prioCls = { "Haute": "lvl-high", "Moyenne": "lvl-mid", "Basse": "lvl-low" };
    bars(byId("review-bars"), rv.byPriority.map(function (p) {
      return { label: p.priority + " : " + plural(p.decided, "décidée", "décidées"), count: p.count, cls: prioCls[p.priority] };
    }), "label");
    byId("review-hint").textContent = reviewHint(rv);
    show("review-block");
  }

  /* ---------- révocations par échéance et vérification ---------- */
  function verificationStatus(i) {
    var failed = i.status === "Échec" || i.status === "Hors délai";
    return { text: i.status.toLowerCase(), cls: failed ? "overdue" : "" };
  }

  var verifLabels = {
    "Vérifiée": ["retirée avec son ticket", "retirées avec leur ticket"],
    "Vérifiée, non tracée": ["retirée sans exécution déclarée (à rattacher à un ticket)", "retirées sans exécution déclarée (à rattacher à un ticket)"],
    "En attente": ["en attente", "en attente"],
    "Hors délai": ["hors délai", "hors délai"],
    "Échec": ["échec : accès toujours présent", "échecs : accès toujours présent"]
  };

  function renderVerification(vf) {
    if (!vf) return;
    byId("verif-hint").textContent =
      "Contrôlé dans un nouvel audit de l'annuaire le " + dmy(vf.verifiedOn) + " : " +
      vf.byStatus.map(function (st) {
        var lb = verifLabels[st.status] || [st.status.toLowerCase(), st.status.toLowerCase()];
        return plural(st.count, lb[0], lb[1]);
      }).join(", ") + ".";
    byId("verif-count").textContent = n(vf.items.length);
    table("verif-table", ["Personne", "Rôle", "Ticket", "Statut", "Constat"], vf.items,
      function (i) {
        return [i.person, i.role, i.ticket || "-", verificationStatus(i), i.detail || "accès disparu de l'annuaire"];
      });
    show("verif-block");
  }

  function renderRemediation() {
    var rem = M.remediation;
    if (!rem?.byDue?.length) return;
    bars(byId("remediation-bars"), rem.byDue.map(function (d) {
      return { label: "échéance " + dmy(d.dueDate), count: d.count };
    }), "label");
    byId("remediation-hint").textContent =
      "Toutes les révocations de la campagne, par date limite : 15 jours pour une application Très élevé ou un rôle Admin, 30 jours sinon. Au " +
      asOf + " : " + (rem.overdue ? n(rem.overdue) + " hors délai." : "aucune hors délai.");
    renderVerification(rem.verification);
    show("remediation-block");
  }

  /* ---------- départs : délai de désactivation ---------- */
  function slaCell(d) {
    if (d.slaRespected === "Non") return { text: "dépassée", cls: "overdue" };
    return { text: d.slaRespected === "Oui" ? "respectée" : "-", cls: "" };
  }

  function renderLeavers() {
    var lv = M.leavers;
    if (!lv?.items?.length) return;
    byId("leaver-hint").textContent =
      "Cible : compte désactivé dans les " + n(lv.slaHours) + " h suivant l'évènement RH. " +
      plural(lv.withinSla, "départ", "départs") + " dans la cible sur " + plural(lv.measured, "mesuré", "mesurés") + " (registre de preuve des départs).";
    table("leaver-table", ["Compte", "Motif", "Évènement RH", "Désactivé le", "Délai", "Cible"], lv.items,
      function (d) {
        var delay = d.delayHours == null ? "-" : n(d.delayHours) + " h";
        return [d.account, d.reason, d.eventDate ? frDates(d.eventDate) : "-", frDates(d.disabledAt), delay, slaCell(d)];
      });
    show("leaver-block");
  }

  /* ---------- modèle de rôles : criticité, propriétaires, MFA, familles ---------- */
  function renderCriticality(rm) {
    if (!rm.criticality?.length) return;
    bars(byId("crit-bars"), rm.criticality.map(function (c) {
      return { label: c.level, count: c.count, cls: critCls[c.level] };
    }), "label");
    var ul = byId("crit-apps");
    rm.criticality.forEach(function (c) {
      if (!c.count) return;
      var li = el("li");
      li.appendChild(el("b", { text: c.level + " : " }));
      li.appendChild(document.createTextNode(c.applications));
      ul.appendChild(li);
    });
    (rm.iamTools || []).forEach(function (t) {
      var li = el("li");
      li.appendChild(el("b", { text: t.criticality + ", outil d'administration des accès : " }));
      li.appendChild(document.createTextNode(t.application + " : " + t.reason));
      ul.appendChild(li);
    });
  }

  function renderOwners(ow) {
    if (!ow) return;
    var tools = ow.tools ? " ; " + n(ow.toolsWithOwner) + " outils d'administration des accès sur " + n(ow.tools) + " aussi" : "";
    var li = el("li");
    li.appendChild(el("b", { text: "Propriétaires : " }));
    li.appendChild(document.createTextNode(n(ow.withOwner) + " applications sur " + n(ow.applications) +
      " ont un propriétaire, " + n(ow.withBackup) + " un suppléant" + tools +
      (ow.fromCmdb ? " (catalogue de la CMDB)." : ".")));
    byId("crit-apps").appendChild(li);
  }

  function renderMfa() {
    var mf = M.mfa;
    if (!mf?.items?.length) return;
    byId("mfa-hint").textContent =
      "Politique d'authentification Okta lue par l'API : " + plural(mf.compliant, "application conforme", "applications conformes") + " sur " + n(mf.checked) + ".";
    table("mfa-table", ["Application", "Criticité", "Exigé", "Obtenu", "Statut"], mf.items,
      function (i) {
        var status = i.status === "Non conforme" ? { text: "non conforme", cls: "overdue" } : i.status.toLowerCase();
        return [i.application, i.criticality, i.required || "-", i.effective, status];
      });
    show("mfa-block");
  }

  function renderRoleModel() {
    var rm = M.roleModel;
    if (!rm?.criticality?.length && !rm?.families?.length) return;
    renderCriticality(rm);
    renderOwners(rm.owners);
    renderMfa();
    var privCls = { "Critique": "lvl-high", "Élevé": "lvl-mid", "Faible": "lvl-low", "À qualifier": "lvl-low" };
    bars(byId("family-bars"), (rm.families || []).map(function (f) {
      return { label: f.family + " (" + f.privilegeLevel + ")", count: f.count, cls: privCls[f.privilegeLevel] };
    }), "label");
    show("role-model");
  }

  /* ---------- catalogue : nommage, comptes à privilèges, bastion, identités non humaines ---------- */
  function renderNaming(nm) {
    if (!nm) return;
    var waiting = (nm.notAudited || []).map(function (a) { return a.application + " : " + plural(a.roles, "rôle", "rôles"); });
    byId("naming-hint").textContent =
      "Format attendu : <préfixe application>-<fonction>. " + n(nm.compliant) + " rôles conformes sur les " + n(nm.total) + " du modèle" +
      " (" + pct(nm.rate) + ")" + (waiting.length ? ", dont des rôles préparés pas encore dans l'audit de l'annuaire (" + waiting.join(", ") + ")" : "") +
      ". Écarts et noms suggérés :";
    table("naming-table", ["Rôle", "Écart", "Suggestion"], nm.issues,
      function (i) { return [i.role, i.issues, i.suggestion || "à supprimer ou à qualifier"]; });
  }

  function renderBastion() {
    var bs = M.bastion;
    if (bs?.sessions == null) return;
    bars(byId("bastion-bars"), [
      { label: "Sessions conformes (ticket valide, enregistrées)", count: bs.compliant, cls: "lvl-low" },
      { label: "Sessions hors ticket ou sans enregistrement", count: bs.sessions - bs.compliant - bs.breakGlass, cls: "lvl-high" },
      { label: "Accès de secours (compte local du bastion)", count: bs.breakGlass, cls: "lvl-mid" },
      { label: "RDP sur le DC hors bastion", count: bs.directRdp, cls: "lvl-high" }
    ], "label");
    var viaBastion = bs.dcLogons > 1 ? "toutes par le compte du bastion." : "par le compte du bastion.";
    byId("bastion-hint").textContent =
      plural(bs.compliant, "session conforme", "sessions conformes") + " sur " + n(bs.sessions) + " : connexion par Okta avec deux facteurs, accès juste-à-temps, " +
      "mot de passe injecté depuis le coffre puis changé, session enregistrée. Sur le DC, " + plural(bs.dcLogons, "ouverture", "ouvertures") +
      " de session RDP, " + (bs.directRdp ? n(bs.directRdp) + " hors bastion." : viaBastion);
    show("bastion-block");
  }

  function renderNhi() {
    var nh = M.nhi;
    if (!nh) return;
    bars(byId("nhi-bars"), [
      { label: "Risque élevé", count: nh.high, cls: "lvl-high" },
      { label: "Risque moyen", count: nh.medium, cls: "lvl-mid" },
      { label: "Conformes", count: nh.compliant, cls: "lvl-low" },
      { label: "Désactivées (à supprimer après la quarantaine)", count: nh.disabled || 0, cls: "lvl-mid" }
    ], "label");
    byId("nhi-hint").textContent =
      plural(nh.compliant, "identité conforme", "identités conformes") + " sur " + n(nh.total) + " (" +
      nh.byKind.map(function (b) { return b.kind + " : " + n(b.count); }).join(" ; ") +
      ") : propriétaire nominatif et présent, secret récent et sous coffre, usage, déclaration au registre ; jeton au rôle minimal, application authentifiée par clé.";
    byId("nhi-count").textContent = n(nh.items.length);
    table("nhi-table", ["Identité", "Type", "Risque", "Constats", "Reviewer"], nh.items,
      function (i) { return [i.identity, i.kind, i.risk, i.findings, i.reviewer]; });
    show("nhi-block");
  }

  function renderPrivileged(pv) {
    if (!pv) return;
    byId("priv-hint").textContent =
      n(pv.withRoles) + " comptes détiennent un rôle Admin : " + n(pv.dedicated) + " comptes d'administration dédiés, " +
      n(pv.nominative) + " comptes nominatifs. " + n(pv.compliant) + " comptes conformes sur " + n(pv.examined) + " examinés.";
    bars(byId("priv-bars"), pv.byFinding.map(function (b) {
      return { label: b.finding, count: b.count, cls: "lvl-high" };
    }), "label");
    renderBastion();
    renderNhi();
    byId("priv-count").textContent = n(pv.items.length);
    table("priv-table", ["Compte", "Type", "Rôles Admin", "Constat"], pv.items,
      function (i) { return [i.account, i.type, i.roles || "-", i.findings]; });
  }

  function renderCatalog() {
    var nm = M.roleModel?.naming, pv = M.privileged;
    if (!nm && !pv) return;
    renderNaming(nm);
    renderPrivileged(pv);
    show("catalog");
  }

  /* ---------- SoD qualifiée : niveaux, criticité ---------- */
  function renderSodQualified() {
    if (!qualified) return;
    var lvlChip = { "Critique": ["sev-high", "▲"], "Élevé": ["sev-mid", "◆"], "Modéré": ["sev-low", "●"] };
    var lc = byId("sod-level-chips");
    M.sod.byLevel.forEach(function (x) {
      var c = lvlChip[x.level] || ["sev-low", "●"];
      lc.appendChild(el("span", { class: "chip " + c[0], text: c[1] + " " + x.level + " : " + n(x.count) }));
    });
    bars(byId("sod-crit-bars"), M.sod.byCriticality.map(function (c) {
      return { label: c.criticality, count: c.count, cls: critCls[c.criticality] };
    }), "label");
    byId("sod-hint").textContent =
      "Échéance comptée depuis la première détection : 1 jour pour une règle Critique (sans dérogation possible), 5 jours pour Élevé. " +
      "Les violations issues d'une règle « À valider » sont remontées sans échéance. Au " + asOf + " : " + n(k.sodOverdue) + " hors délai.";
    byId("sod-bars-slot").appendChild(byId("sod-bars"));
    show("sod-qualif");
  }

  /* ---------- gravité des comptes à risque ---------- */
  var sevClass = { "Élevée": "sev-high", "Moyenne": "sev-mid", "Faible": "sev-low" };
  var sevIcon = { "Élevée": "▲", "Moyenne": "◆", "Faible": "●" };

  function renderAccounts() {
    var ac = M.accounts;
    bars(byId("account-bars"), ac.bySignal.map(function (b) {
      return { label: b.signal + (b.treated ? " (" + plural(b.treated, "traité", "traités") + ")" : ""), count: b.count };
    }), "label");
    byId("account-hint").textContent = ac.asOf
      ? "Comptes signalés au départ, suivis au relevé du " + dmy(ac.asOf) + " : un compte est traité quand le relevé le trouve désactivé et sans plus aucun accès. " +
        "Les barres comptent ce qui reste ouvert ; le détail d'un constat (jours d'inactivité) est celui du départ."
      : "Constats de la détection des comptes dormants, orphelins, leavers actifs et désactivés avec accès.";
  }

  function renderSeverityChips() {
    var chips = byId("severity-chips");
    ["Élevée", "Moyenne", "Faible"].forEach(function (sv) {
      var found = M.accounts.bySeverity.find(function (x) { return x.severity === sv; });
      chips.appendChild(el("span", { class: "chip " + sevClass[sv], text: sevIcon[sv] + " " + sv + " : " + n(found ? found.count : 0) }));
    });
  }

  /* ---------- tables de détail ---------- */
  function renderSodTable() {
    byId("sod-count").textContent = n(M.sod.violations.length);
    if (!qualified) {
      table("sod-table", ["Personne", "Règle", "Accès 1", "Accès 2"], M.sod.violations,
        function (v) { return [v.person, v.rule, v.access1, v.access2]; }, "sod-filter");
      return;
    }
    table("sod-table", ["Personne", "Règle", "Niveau", "Criticité app.", "Statut", "Dérogation", "Échéance"], M.sod.violations,
      function (v) {
        var due = v.dueDate ? dmy(v.dueDate) : "-";
        return [v.person, noDash(v.rule), v.level || "-", v.criticality || "-", v.status || "-", v.exception ? frDates(v.exception) : "-",
          v.overdue ? { text: due + " (dépassée)", cls: "overdue" } : due];
      }, "sod-filter");
  }

  function alibiHint() {
    var txt = M.alibiAsOf ? "Recherchés dans l'audit du relevé du " + dmy(M.alibiAsOf) + " : " : "";
    txt += n(k.alibiEmpty) + " vides, " + n(k.alibiNearEmpty) + " quasi-vides. ";
    if (k.alibiByRevocation) {
      txt += plural(k.alibiByRevocation, "rôle a été vidé ou réduit", "rôles ont été vidés ou réduits") +
        " par les révocations de la campagne : à redemander si le besoin existe, sinon à supprimer. ";
    }
    return txt + "Un rôle Admin tenu par un seul administrateur est signalé par l'outil, ce n'est pas forcément une anomalie.";
  }

  function renderDetailTables() {
    renderSodTable();
    var asOfAcc = M.accounts.asOf ? dmy(M.accounts.asOf) : "";
    table("risk-table", ["Compte", "Signal", "Gravité", "Accès détenus au départ", "Détail", "Statut"], M.accounts.items,
      function (a) {
        var status = a.treated ? "traité au relevé du " + asOfAcc : { text: "ouvert", cls: "overdue" };
        return [a.account, a.signal, (sevIcon[a.severity] || "") + " " + a.severity, a.roles || "-", frDates(a.detail), status];
      }, "risk-filter");
    byId("alibi-hint").textContent = alibiHint();
    byId("alibi-count").textContent = n(M.alibi.length);
    table("alibi-table", ["Application", "Rôle", "Membres", "Signal", "Cause"], M.alibi,
      function (a) {
        var members = a.originMembers != null && a.originMembers !== a.members ? n(a.members) + " (" + n(a.originMembers) + " au départ)" : n(a.members);
        return [a.application, a.role, members, noDash(a.signal), a.byRevocation ? "révocation de la campagne" : "-"];
      });
  }

  renderHeader();
  renderKpis();
  renderCompare();
  renderSeries();
  renderCampaign();
  renderAccounts();
  bars(byId("sod-bars"), M.sod.byRule.map(function (r) { return { rule: noDash(r.rule), count: r.count }; }), "rule");
  renderCampaignCriticality();
  renderReview();
  renderRemediation();
  renderLeavers();
  renderRoleModel();
  renderCatalog();
  renderSodQualified();
  renderSeverityChips();
  renderDetailTables();

  byId("generated").textContent = "Indicateurs calculés le " + frDates(M.generatedAt) + ".";
  show("app");
})();
