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

  function el(tag, attrs, children) {
    var node = document.createElement(tag);
    if (attrs) {
      Object.keys(attrs).forEach(function (k) {
        if (k === "text") node.textContent = attrs[k];
        else if (k === "class") node.className = attrs[k];
        else node.setAttribute(k, attrs[k]);
      });
    }
    (children || []).forEach(function (c) { node.appendChild(c); });
    return node;
  }

  function svg(tag, attrs) {
    var node = document.createElementNS("http://www.w3.org/2000/svg", tag);
    Object.keys(attrs || {}).forEach(function (k) { node.setAttribute(k, attrs[k]); });
    return node;
  }

  var k = M.kpis, s = M.scope;
  // Les violations sont-elles qualifiées (niveau, statut, échéance) ? Faux pour un ancien jeu de données.
  var qualified = !!(M.sod && M.sod.byLevel && M.sod.violations.some(function (v) { return v.level; }));
  var asOf = M.asOf ? M.asOf.split("-").reverse().join("/") : "";

  /* ---------- en-tête ---------- */
  document.getElementById("scope-line").textContent =
    "Périmètre : " + n(s.applications) + " applications, " + n(s.roles) + " rôles, " + n(s.people) +
    " personnes (dont " + n(s.privilegedPeople) + " avec un rôle Admin). Campagne au " + asOf +
    (M.remediation.verification ? ", révocations vérifiées dans l'annuaire au " + M.remediation.verification.verifiedOn.split("-").reverse().join("/") : "") + ".";

  /* ---------- KPI ---------- */
  var kpiDefs = [
    { tone: "amber", label: "Violations SoD en cours", value: n(k.sodViolations),
      sub: n(k.sodPeople) + " personnes concernées" + (qualified ? ", dont " + n(k.sodCritical) + " Critique" : "") + (k.sodTracked > k.sodViolations ? " · " + n(k.sodTracked - k.sodViolations) + " levées sur " + n(k.sodTracked) + " relevées" : "") },
    qualified ? { tone: "amber", label: "SoD hors délai", value: n(k.sodOverdue),
      sub: "au " + asOf + " ; " + n(k.sodPending) + " à valider, " + n(k.exceptionsActive) + " dérogation active, " + n(k.exceptionsExpired) + " expirée" } : null,
    { tone: "red", label: "Comptes à risque", value: n(k.riskAccounts), sub: n(k.riskFindings) + " constats (dormants, orphelins, leavers actifs)" },
    { tone: "blue", label: "Rôles alibi", value: n(k.alibiRoles), sub: n(k.alibiEmpty) + " vides, " + n(k.alibiNearEmpty) + " quasi-vides" },
    { tone: "teal", label: "Accès à révoquer", value: n(k.revocations), sub: "issus de la campagne de recertification" +
      (M.remediation.verification ? " ; vérifiés dans l'annuaire : " + n(M.remediation.verification.verified) + ", échec : " + n(M.remediation.verification.failed) : "") },
    (M.roleModel && M.roleModel.naming) ? { tone: "blue", label: "Rôles bien nommés", value: pct(k.namingRate),
      sub: n(M.roleModel.naming.compliant) + " sur " + n(M.roleModel.naming.total) + " ; " + n(M.roleModel.naming.issues.length) + " écarts" } : null,
    (M.leavers && M.leavers.measured) ? { tone: "teal", label: "Départs traités sous 24 h", value: n(M.leavers.withinSla) + " / " + n(M.leavers.measured),
      sub: "délai moyen " + n(M.leavers.avgDelay) + " h, maximum " + n(M.leavers.maxDelay) + " h" } : null,
    (M.mfa && M.mfa.checked) ? { tone: "blue", label: "MFA conforme à la criticité", value: n(M.mfa.compliant) + " / " + n(M.mfa.checked),
      sub: "applications Okta ; 2 facteurs exigés si Très élevé ou Élevé" } : null,
    M.privileged ? { tone: "red", label: "Admin sur compte nominatif", value: n(k.privilegedNominative),
      sub: "sur " + n(M.privileged.withRoles) + " comptes avec un rôle Admin ; " + n(M.privileged.dedicated) + " comptes dédiés" } : null,
    M.nhi ? { tone: "amber", label: "Identités non humaines conformes", value: n(M.nhi.compliant) + " / " + n(M.nhi.total),
      sub: n(M.nhi.high) + " à risque élevé" + (M.nhi.disabled ? ", " + n(M.nhi.disabled) + " désactivées" : "") + " ; comptes de service et de test, jetons et applications Okta" } : null,
    { tone: "teal", label: "Campagne décidée", value: pct(k.decidedPercent), sub: n(M.campaign.approved + M.campaign.revoked) + " lignes sur " + n(k.campaignLines) +
      (function () {
        var hp = M.campaign.review && (M.campaign.review.byPriority || []).filter(function (p) { return p.priority === "Haute"; })[0];
        return hp ? " ; priorité Haute : " + n(hp.decided) + " sur " + n(hp.count) : "";
      })() }
  ];
  var kpis = document.getElementById("kpis");
  kpiDefs.forEach(function (d) {
    if (!d) return;
    kpis.appendChild(el("div", { class: "kpi t-" + d.tone }, [
      el("div", { class: "label", text: d.label }),
      el("div", { class: "value", text: d.value }),
      el("div", { class: "sub", text: d.sub })
    ]));
  });

  /* ---------- comparaison des instantanés ---------- */
  var cmp = document.getElementById("compare");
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
    thead.appendChild(el("th", { class: "num", text: h.label + " (" + h.date + ")" }));
  });
  cmp.appendChild(el("thead", null, [thead]));
  var tbody = el("tbody");
  rows.forEach(function (r) {
    var tr = el("tr", null, [el("td", { text: r[0] })]);
    hist.forEach(function (h) {
      var v = h[r[1]];
      // Valeur recalculée a posteriori (outils actuels sur les données de l'époque) : astérisque,
      // source en infobulle. Valeur absente : la raison, quand elle est connue.
      var note = h.recomputed && h.recomputed[r[1]];
      var why = h.unavailable && h.unavailable[r[1]];
      var td = v == null
        ? el("td", { class: "num muted", text: why || "non mesuré" })
        : el("td", { class: "num", text: n(v) + (note ? " *" : "") });
      if (note) td.title = note;
      tr.appendChild(td);
    });
    tbody.appendChild(tr);
  });
  cmp.appendChild(tbody);

  /* ---------- série des campagnes (un point par campagne close) ---------- */
  var series = M.campaignSeries || [];
  if (series.length) {
    document.getElementById("series-block").hidden = false;
    var st = document.getElementById("series-table");
    var sh = el("tr", null, [el("th", { text: "Campagne" })]);
    series.forEach(function (p) { sh.appendChild(el("th", { class: "num", text: p.campaign.replace("campagne-", "Campagne ") + " (" + p.asOf + ")" })); });
    st.appendChild(el("thead", null, [sh]));
    var sb = el("tbody");
    [["Lignes à revoir", function (p) { return n(p.lines); }],
     ["Lignes décidées", function (p) { return n(p.decided); }],
     ["Taux de traitement", function (p) { return n(p.treatmentRate) + " %"; }],
     ["Révocations décidées", function (p) { return n(p.revoked); }],
     ["Score de risque (somme)", function (p) { return n(p.riskScoreTotal); }],
     ["Cumuls SoD (dont Critique)", function (p) { return n(p.sodViolations) + " (" + n(p.sodCritical) + ")"; }],
     ["Scellée", function (p) { return p.sealed ? "oui" : "non"; }],
     ["Événement", function (p) { return p.event || "—"; }]].forEach(function (r) {
      var tr = el("tr", null, [el("td", { text: r[0] })]);
      series.forEach(function (p) { tr.appendChild(el("td", { class: "num", text: r[1](p) })); });
      sb.appendChild(tr);
    });
    st.appendChild(sb);
  }

  /* ---------- donut de la campagne ---------- */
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
    chart.appendChild(svg("circle", {
      cx: 90, cy: 90, r: R, fill: "none", stroke: sg.color, "stroke-width": 22,
      "stroke-dasharray": Math.max(len - 2, 0) + " " + (CIRC - Math.max(len - 2, 0)),
      "stroke-dashoffset": -offset, transform: "rotate(-90 90 90)"
    }));
    offset += len;
  });
  var t1 = svg("text", { x: 90, y: 92, "text-anchor": "middle", class: "donut-total" }); t1.textContent = n(total);
  var t2 = svg("text", { x: 90, y: 110, "text-anchor": "middle", class: "donut-sub" }); t2.textContent = "lignes";
  chart.appendChild(t1); chart.appendChild(t2);
  document.getElementById("donut").appendChild(chart);

  var legend = document.getElementById("campaign-legend");
  segs.forEach(function (sg) {
    var sw = el("span", { class: "swatch" }); sw.style.background = sg.color;
    legend.appendChild(el("li", null, [
      sw,
      el("span", { text: sg.icon + " " + sg.label }),
      el("span", { class: "n", text: n(sg.n) + " (" + pct(100 * sg.n / total) + ")" })
    ]));
  });
  document.getElementById("campaign-hint").textContent =
    "Seules les lignes liées aux violations SoD et à un mover mal traité ont été décidées, à titre d'exemple : le reste attend la revue des propriétaires d'accès.";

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
  bars(document.getElementById("account-bars"), M.accounts.bySignal, "signal");
  bars(document.getElementById("sod-bars"), M.sod.byRule, "rule");

  /* ---------- campagne par criticité, révocations par échéance ---------- */
  var critCls = { "Très élevé": "lvl-high", "Élevé": "lvl-mid", "Non sensible": "lvl-low" };
  var byCrit = (M.campaign.byCriticality || []);
  if (byCrit.length) {
    bars(document.getElementById("campaign-crit-bars"), byCrit.map(function (c) {
      return { label: c.criticality + " — revue " + (c.frequency || "").toLowerCase(), count: c.count, cls: critCls[c.criticality] };
    }), "label");
    document.getElementById("campaign-crit-block").hidden = false;
  }
  var rv = M.campaign.review;
  if (rv && rv.byPriority && rv.byPriority.length) {
    var prioCls = { "Haute": "lvl-high", "Moyenne": "lvl-mid", "Basse": "lvl-low" };
    bars(document.getElementById("review-bars"), rv.byPriority.map(function (p) {
      return { label: p.priority + " — " + n(p.decided) + " décidée(s)", count: p.count, cls: prioCls[p.priority] };
    }), "label");
    var txt = n(rv.reviewers) + " reviewers ; " + n(rv.selfReviewAvoided) + " lignes confiées au suppléant pour éviter une auto-revue. ";
    if (rv.qualityFindings != null) {
      txt += "Qualité de la revue : " + (rv.qualityFindings ? n(rv.qualityFindings) + " constat(s) (" +
        rv.qualityByType.map(function (q) { return q.finding.toLowerCase() + " " + n(q.count); }).join(", ") + "). " : "aucun constat. ");
    }
    if (rv.defaultRevocations != null) {
      txt += "À la clôture, les lignes non traitées donneraient " + n(rv.defaultRevocations) + " révocations par défaut (Très élevé, rôle Admin ou priorité Haute) et " +
        n(rv.escalations) + " escalades.";
    }
    if (rv.microCertLines != null) {
      txt += " Revue au fil de l'eau : " + n(rv.microCertLines) + " accès de movers en micro-certification, dont " +
        n(rv.microCertPending) + " à décider (échéance à 5 jours après le mouvement).";
    }
    document.getElementById("review-hint").textContent = txt;
    document.getElementById("review-block").hidden = false;
  }
  var rem = M.remediation;
  if (rem && rem.byDue && rem.byDue.length) {
    bars(document.getElementById("remediation-bars"), rem.byDue.map(function (d) {
      return { label: "échéance " + d.dueDate.split("-").reverse().join("/"), count: d.count };
    }), "label");
    document.getElementById("remediation-hint").textContent =
      "15 jours pour une application Très élevé ou un rôle Admin, 30 jours sinon. Hors délai au " + asOf + " : " + n(rem.overdue) + ".";
    var vf = rem.verification;
    if (vf) {
      document.getElementById("verif-hint").textContent =
        "Contrôlé dans un nouvel audit de l'annuaire le " + vf.verifiedOn.split("-").reverse().join("/") + " : " +
        vf.byStatus.map(function (s) { return s.status.toLowerCase() + " : " + n(s.count); }).join(", ") + ".";
      table("verif-table", ["Personne", "Rôle", "Ticket", "Statut", "Constat"], vf.items,
        function (i) {
          return [i.person, i.role, i.ticket || "—",
            i.status === "Échec" || i.status === "Hors délai" ? { text: i.status.toLowerCase(), cls: "overdue" } : i.status.toLowerCase(),
            i.detail || "accès disparu de l'annuaire"];
        });
      document.getElementById("verif-block").hidden = false;
    }
    document.getElementById("remediation-block").hidden = false;
  }

  /* ---------- départs : délai de désactivation ---------- */
  var lv = M.leavers;
  if (lv && lv.items && lv.items.length) {
    document.getElementById("leaver-hint").textContent =
      "Cible : compte désactivé dans les " + n(lv.slaHours) + " h suivant l'évènement RH. " +
      n(lv.withinSla) + " départ(s) dans la cible sur " + n(lv.measured) + " mesuré(s).";
    table("leaver-table", ["Compte", "Motif", "Évènement RH", "Désactivé le", "Délai", "Cible"], lv.items,
      function (d) {
        var delay = d.delayHours == null ? "—" : n(d.delayHours) + " h";
        return [d.account, d.reason, d.eventDate || "—", d.disabledAt, delay,
          d.slaRespected === "Non" ? { text: "dépassée", cls: "overdue" } : (d.slaRespected === "Oui" ? "respectée" : "—")];
      });
    document.getElementById("leaver-block").hidden = false;
  }

  /* ---------- modèle de rôles : criticité, familles ---------- */
  var rm = M.roleModel;
  if (rm && ((rm.criticality && rm.criticality.length) || (rm.families && rm.families.length))) {
    if (rm.criticality && rm.criticality.length) {
      bars(document.getElementById("crit-bars"), rm.criticality.map(function (c) {
        return { label: c.level, count: c.count, cls: critCls[c.level] };
      }), "label");
      var ul = document.getElementById("crit-apps");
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
        li.appendChild(document.createTextNode(t.application + " — " + t.reason));
        ul.appendChild(li);
      });
    }
    var ow = rm.owners;
    if (ow) {
      var li = el("li");
      li.appendChild(el("b", { text: "Propriétaires : " }));
      li.appendChild(document.createTextNode(n(ow.withOwner) + " applications sur " + n(ow.applications) +
        " ont un propriétaire, " + n(ow.withBackup) + " un suppléant" +
        (ow.tools ? " ; " + n(ow.toolsWithOwner) + " outils d'administration des accès sur " + n(ow.tools) + " aussi" : "") +
        (ow.fromCmdb ? " (catalogue de la CMDB)." : ".")));
      document.getElementById("crit-apps").appendChild(li);
    }
    var mf = M.mfa;
    if (mf && mf.items && mf.items.length) {
      document.getElementById("mfa-hint").textContent =
        "Politique d'authentification Okta lue par l'API : " + n(mf.compliant) + " application(s) conforme(s) sur " + n(mf.checked) + ".";
      table("mfa-table", ["Application", "Criticité", "Exigé", "Obtenu", "Statut"], mf.items,
        function (i) {
          return [i.application, i.criticality, i.required || "—", i.effective,
            i.status === "Non conforme" ? { text: "non conforme", cls: "overdue" } : i.status.toLowerCase()];
        });
      document.getElementById("mfa-block").hidden = false;
    }
    var privCls = { "Critique": "lvl-high", "Élevé": "lvl-mid", "Faible": "lvl-low", "À qualifier": "lvl-low" };
    bars(document.getElementById("family-bars"), (rm.families || []).map(function (f) {
      return { label: f.family + " (" + f.privilegeLevel + ")", count: f.count, cls: privCls[f.privilegeLevel] };
    }), "label");
    document.getElementById("role-model").hidden = false;
  }

  /* ---------- catalogue : nommage, comptes à privilèges ---------- */
  var nm = rm && rm.naming, pv = M.privileged;
  if (nm || pv) {
    if (nm) {
      document.getElementById("naming-hint").textContent =
        "Format attendu : <préfixe application>-<fonction>. " + n(nm.compliant) + " rôles conformes sur " + n(nm.total) +
        " (" + pct(nm.rate) + "). Écarts et noms suggérés :";
      table("naming-table", ["Rôle", "Écart", "Suggestion"], nm.issues,
        function (i) { return [i.role, i.issues, i.suggestion || "à supprimer ou à qualifier"]; });
    }
    if (pv) {
      document.getElementById("priv-hint").textContent =
        n(pv.withRoles) + " comptes détiennent un rôle Admin : " + n(pv.dedicated) + " comptes d'administration dédiés, " +
        n(pv.nominative) + " comptes nominatifs. " + n(pv.compliant) + " comptes conformes sur " + n(pv.examined) + " examinés.";
      bars(document.getElementById("priv-bars"), pv.byFinding.map(function (b) {
        return { label: b.finding, count: b.count, cls: "lvl-high" };
      }), "label");
      var bs = M.bastion;
      if (bs && bs.sessions != null) {
        bars(document.getElementById("bastion-bars"), [
          { label: "Sessions conformes (ticket valide, enregistrées)", count: bs.compliant, cls: "lvl-low" },
          { label: "Sessions hors ticket ou sans enregistrement", count: bs.sessions - bs.compliant - bs.breakGlass, cls: "lvl-high" },
          { label: "Accès de secours (compte local du bastion)", count: bs.breakGlass, cls: "lvl-mid" },
          { label: "RDP sur le DC hors bastion", count: bs.directRdp, cls: "lvl-high" }
        ], "label");
        document.getElementById("bastion-hint").textContent =
          n(bs.compliant) + " session(s) conforme(s) sur " + n(bs.sessions) + " : connexion par Okta avec deux facteurs, accès juste-à-temps, " +
          "mot de passe injecté depuis le coffre puis changé, session enregistrée. Sur le DC, " + n(bs.dcLogons) +
          " ouverture(s) de session RDP, " + (bs.directRdp ? n(bs.directRdp) + " hors bastion." : "toutes par le compte du bastion.");
        document.getElementById("bastion-block").hidden = false;
      }
      var nh = M.nhi;
      if (nh) {
        bars(document.getElementById("nhi-bars"), [
          { label: "Risque élevé", count: nh.high, cls: "lvl-high" },
          { label: "Risque moyen", count: nh.medium, cls: "lvl-mid" },
          { label: "Conformes", count: nh.compliant, cls: "lvl-low" },
          { label: "Désactivées (à supprimer après la quarantaine)", count: nh.disabled || 0, cls: "lvl-mid" }
        ], "label");
        document.getElementById("nhi-hint").textContent =
          n(nh.compliant) + " identité(s) conforme(s) sur " + n(nh.total) + " (" +
          nh.byKind.map(function (b) { return b.kind + " : " + n(b.count); }).join(" ; ") +
          ") : propriétaire nominatif et présent, secret récent et sous coffre, usage, déclaration au registre ; jeton au rôle minimal, application authentifiée par clé.";
        document.getElementById("nhi-count").textContent = n(nh.items.length);
        table("nhi-table", ["Identité", "Type", "Risque", "Constats", "Reviewer"], nh.items,
          function (i) { return [i.identity, i.kind, i.risk, i.findings, i.reviewer]; });
        document.getElementById("nhi-block").hidden = false;
      }
      document.getElementById("priv-count").textContent = n(pv.items.length);
      table("priv-table", ["Compte", "Type", "Rôles Admin", "Constat"], pv.items,
        function (i) { return [i.account, i.type, i.roles || "—", i.findings]; });
    }
    document.getElementById("catalog").hidden = false;
  }

  /* ---------- SoD qualifiée : niveaux, criticité ---------- */
  if (qualified) {
    var lvlChip = { "Critique": ["sev-high", "▲"], "Élevé": ["sev-mid", "◆"], "Modéré": ["sev-low", "●"] };
    var lc = document.getElementById("sod-level-chips");
    M.sod.byLevel.forEach(function (x) {
      var c = lvlChip[x.level] || ["sev-low", "●"];
      lc.appendChild(el("span", { class: "chip " + c[0], text: c[1] + " " + x.level + " : " + n(x.count) }));
    });
    bars(document.getElementById("sod-crit-bars"), M.sod.byCriticality.map(function (c) {
      return { label: c.criticality, count: c.count, cls: critCls[c.criticality] };
    }), "label");
    document.getElementById("sod-hint").textContent =
      "Échéance comptée depuis la première détection : 1 jour pour une règle Critique (sans dérogation possible), 5 jours pour Élevé. " +
      "Les violations issues d'une règle « À valider » sont remontées sans échéance. Au " + asOf + " : " + n(k.sodOverdue) + " hors délai.";
    document.getElementById("sod-bars-slot").appendChild(document.getElementById("sod-bars"));
    document.getElementById("sod-qualif").hidden = false;
  }

  var sevClass = { "Élevée": "sev-high", "Moyenne": "sev-mid", "Faible": "sev-low" };
  var sevIcon = { "Élevée": "▲", "Moyenne": "◆", "Faible": "●" };
  var chips = document.getElementById("severity-chips");
  ["Élevée", "Moyenne", "Faible"].forEach(function (sv) {
    var found = M.accounts.bySeverity.filter(function (x) { return x.severity === sv; })[0];
    chips.appendChild(el("span", { class: "chip " + sevClass[sv], text: sevIcon[sv] + " " + sv + " : " + n(found ? found.count : 0) }));
  });

  /* ---------- tables filtrables ---------- */
  function table(id, headers, data, cells, filterId) {
    var tbl = document.getElementById(id);
    tbl.appendChild(el("thead", null, [el("tr", null, headers.map(function (h) { return el("th", { text: h }); }))]));
    var body = el("tbody");
    tbl.appendChild(body);
    function render(q) {
      body.textContent = "";
      var needle = (q || "").trim().toLowerCase();
      data.forEach(function (row) {
        var cs = cells(row);
        // Une cellule est un texte, ou { text, cls } pour la mettre en évidence.
        var texts = cs.map(function (c) { return c && c.text !== undefined ? c.text : c; });
        if (needle && texts.join(" ").toLowerCase().indexOf(needle) === -1) return;
        body.appendChild(el("tr", null, cs.map(function (c) {
          return c && c.text !== undefined ? el("td", { text: c.text, class: c.cls || "" }) : el("td", { text: c });
        })));
      });
    }
    render("");
    if (filterId) document.getElementById(filterId).addEventListener("input", function (e) { render(e.target.value); });
  }

  document.getElementById("sod-count").textContent = n(M.sod.violations.length);
  if (qualified) {
    table("sod-table", ["Personne", "Règle", "Niveau", "Criticité app.", "Statut", "Dérogation", "Échéance"], M.sod.violations,
      function (v) {
        var due = v.dueDate ? v.dueDate.split("-").reverse().join("/") : "—";
        return [v.person, v.rule, v.level || "—", v.criticality || "—", v.status || "—", v.exception || "—",
          v.overdue ? { text: due + " (dépassée)", cls: "overdue" } : due];
      }, "sod-filter");
  } else {
    table("sod-table", ["Personne", "Règle", "Accès 1", "Accès 2"], M.sod.violations,
      function (v) { return [v.person, v.rule, v.access1, v.access2]; }, "sod-filter");
  }

  table("risk-table", ["Compte", "Signal", "Gravité", "Accès détenus", "Détail"], M.accounts.items,
    function (a) { return [a.account, a.signal, (sevIcon[a.severity] || "") + " " + a.severity, a.roles || "—", a.detail]; }, "risk-filter");

  document.getElementById("alibi-count").textContent = n(M.alibi.length);
  table("alibi-table", ["Application", "Rôle", "Membres", "Signal"], M.alibi,
    function (a) { return [a.application, a.role, String(a.members), a.signal]; });

  document.getElementById("generated").textContent = "Indicateurs calculés le " + M.generatedAt + ".";
  document.getElementById("app").hidden = false;
})();
