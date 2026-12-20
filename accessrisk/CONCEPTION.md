# 🛡️ AccessRisk — cahier de conception

**Identity Risk Intelligence** : consolider les signaux IAM du lab pour évaluer, expliquer et prioriser le
risque de chaque personne. Version 1, **développée et [en ligne](https://anne-laures.github.io/IAM-Governance-Roadmap/accessrisk/)** ;
les choix de calcul sont dans [Décisions](#-décisions).

> Données : lab expérimental `society.local`, campagne close au **28/11/2026**, annuaire relevé le **16/12/2026**, avant puis après les corrections, puis le **19/12/2026** après la clôture de la campagne 2. Aucune donnée d'entreprise.
> Le score est un **indicateur relatif d'aide à la décision**, pas une probabilité de compromission.

## 🔄 1. Ce qui change

| Aujourd'hui | Avec AccessRisk |
|---|---|
| Un indicateur par contrôle | Un profil par personne |
| Un score par couple personne et accès (campagne) | Un score par personne, construit sur les mêmes points |
| Détection d'anomalies | Ordre de traitement, avec ses raisons |

```mermaid
flowchart LR
  S["Sources existantes<br/>campagne, SoD, comptes,<br/>privilèges, mobilités"]:::src --> N["Rapprochement<br/>des identités"]:::eng --> E["Moteur<br/>facteurs, score,<br/>explication"]:::eng --> J[("identity-risk.json")]:::data --> D["Dashboard<br/>AccessRisk"]:::ui
  classDef src fill:#dbeafe,stroke:#1262dc,color:#0f172a
  classDef eng fill:#0a1838,stroke:#0a1838,color:#ffffff
  classDef data fill:#ffffff,stroke:#475569,color:#0f172a
  classDef ui fill:#ddf6f0,stroke:#17bfa0,color:#0f172a
```

**Hors périmètre de la V1** : les identités non humaines (elles gardent leur propre revue), la détection en
temps réel (rôle de Wazuh), toute action automatique sur l'annuaire.

## ⚠️ 2. Facteurs de risque

Les points reprennent ceux de `New-CertificationCampaign.ps1`, pour que le score d'une personne reste
cohérent avec celui de ses lignes de campagne. Les facteurs marqués (nouveau) n'existent pas dans la campagne.

| Facteur | Source | Règle de détection | Points | Limite de la donnée |
|---|---|---|---|---|
| Application critique | `app-criticality.json` | criticité la plus haute des accès de la personne | 1 à 3 | criticité déclarée et déduite, pas mesurée |
| Cumul SoD | `SoD_Violations.csv` | cumul le plus grave ; règle « à valider » = 2 | 2 à 5 | 7 des 21 cumuls reposent sur une règle non validée |
| Cumuls SoD supplémentaires (nouveau) | idem | +1 par cumul distinct au-delà du premier, 2 au plus | 0 à 2 | — |
| Compte à risque | `Dormant_Accounts.csv` | orphelin, départ, désactivé avec accès, dormant : le plus grave | 1 à 4 | dernière connexion approximative dans l'annuaire |
| Droit privilégié | campagne (rôle « Admin ») et `Privileged_Account_Review.csv` | au moins un rôle d'administration | 2 | repose sur le nom des rôles |
| Recertification non faite | `Untreated_Actions.csv` | ligne non traitée sur une application Très élevé | 1 | la campagne d'exemple n'a pas de vrais reviewers |
| Accès non justifié après mobilité (nouveau) | `MoverMicroCertification_*.csv` | ligne sans décision | 1 | 2 personnes concernées |
| Révocation hors délai (nouveau) | `releves/AAAA-MM-JJ/Remediation_Verification.csv` | révocation décidée, toujours présente après l'échéance : une fois par personne | 2 | exécution constatée par audit, pas en temps réel |

**Accès pris en compte** : ceux de la campagne, mis à jour par le dernier relevé de l'annuaire. Un accès retiré
(révocation vérifiée, ou absent du relevé) ne compte plus dans le risque résiduel ; un accès apparu depuis est
évalué.

**Dérogations** (`sod-exceptions.json`) : une dérogation **active** ramène les points du cumul à 1. Une
dérogation **expirée** ou **non recevable** ne change rien. Elle n'ajoute pas de points en plus : ce serait
compter deux fois le même fait.

**Critique d'office** : un compte **orphelin** qui détient un rôle d'administration est classé Critique quel que
soit son score, parce que personne n'en répond. La fiche affiche cette raison. Un seul cas aujourd'hui :
`legacy-admin`.

**Application sans criticité connue** : comptée 2 points, comme « Élevé », plutôt qu'ignorée.

**Classement** : le niveau d'abord, puis le score résiduel, le nombre de facteurs et l'identifiant. Un compte
critique d'office passe donc devant un score plus élevé de niveau « Élevé ».

**Compte neutralisé** : quand le relevé contient l'inventaire des comptes, un compte à risque dont tous les logins
sont désactivés et qui n'a plus aucun accès ne pèse plus dans le risque résiduel.

**Pas de double comptage** : chaque famille de facteurs compte une fois par personne. Un rôle d'administration
vu à la fois par la campagne et par la revue des privilèges vaut 2 points, pas 4.

## 🪪 3. Rapprochement des identités

Réalisé par [`Normalize-Identities.ps1`](Normalize-Identities.ps1), résultat dans
[`data/identities.json`](data/identities.json). Règles, dans l'ordre :

1. **Login** du référentiel RH, qui sert de clé (sans tenir compte de la casse).
2. **Compte d'administration** (`adm-…`) : rattaché à la personne désignée comme propriétaire. Si elle n'a pas
   de compte nominatif, elle reste une personne identifiée, sous le login de son compte d'administration.
3. **Forme « Nom (login) »** : un login connu entre parenthèses prime sur le nom. La micro-certification écrit
   « Julie Masson (jmasson) », la campagne « Julie Masson » : une seule personne.
4. **Nom seul** : accepté seulement s'il désigne un seul compte du référentiel. Deux homonymes ne sont pas
   départagés au hasard.
5. **Tout le reste** : identité à part, marquée **à revoir**, jamais fusionnée sur la ressemblance des noms.

**Résultat sur le lab** (au départ) : 92 identités, dont 88 avec au moins un accès.

| | Nombre |
|---|---|
| Rattachées au référentiel RH | 88, dont 7 administrateurs sans compte nominatif |
| À revoir (absentes du référentiel) | 4 : `legacy-admin`, `old-user01`, `old-user02`, `test-user` |
| Comptes non humains écartés | 9 : service, test et comptes intégrés |

## 🗃️ 4. Modèle de données (`docs/accessrisk/identity-risk.json`)

Produit par [`Get-IdentityRisk.ps1`](Get-IdentityRisk.ps1). Extrait réel du relevé de départ (avant les corrections), abrégé (chaque identité porte aussi
ses accès, ses dérogations et le détail de chaque facteur) :

```json
{
  "rank": 1,
  "identityId": "bhenry",
  "displayName": "Bastien Henry",
  "matching": "referentiel",
  "accounts": [
    "bhenry"
  ],
  "inherentScore": 14,
  "residualScore": 14,
  "level": "CRITICAL",
  "override": "",
  "summary": "Séparation des tâches (+5), Application critique (+3), Droit privilégié (+2), Révocation hors délai (+2), Recertification non faite (+1), Cumuls supplémentaires (+1)",
  "factors": [
    {
      "type": "APP_CRITICALITY",
      "points": 3,
      "residualPoints": 3,
      "sources": [
        "CertificationCampaign.csv"
      ]
    },
    {
      "type": "SOD",
      "points": 5,
      "residualPoints": 5,
      "sources": [
        "SoD_Violations.csv"
      ]
    },
    {
      "type": "SOD_EXTRA",
      "points": 1,
      "residualPoints": 1,
      "sources": [
        "SoD_Violations.csv"
      ]
    },
    {
      "type": "PRIVILEGED_ACCESS",
      "points": 2,
      "residualPoints": 2,
      "sources": [
        "CertificationCampaign.csv",
        "Privileged_Account_Review.csv"
      ]
    },
    {
      "type": "RECERTIFICATION_PENDING",
      "points": 1,
      "residualPoints": 1,
      "sources": [
        "Untreated_Actions.csv"
      ]
    },
    {
      "type": "REVOCATION_OVERDUE",
      "points": 2,
      "residualPoints": 2,
      "sources": [
        "Remediation_Verification.csv"
      ]
    }
  ],
  "recommendations": [
    "Appliquer la révocation décidée, en retard depuis le 2026-12-13 : CoreBanking-Admin, Paiements-Validateur",
    "Retirer l'un des deux rôles : CoreBanking:CoreBanking-Admin ou Paiements-SEPA:Paiements-Validateur"
  ]
}
```

- **Risque inhérent** : avant dérogations et remédiations.
- **Risque résiduel** : une dérogation active ramène le cumul à 1 point ; un accès **retiré** de
  l'annuaire ne compte plus, et le cumul qu'il créait est levé.

## 🧮 5. Calcul du score : trois options mesurées sur le lab

Comparaison faite avant le moteur, sans les remédiations.

88 personnes avec au moins un accès (les 4 comptes de service de la campagne sont écartés).

| | A. Ligne la plus haute | B. Somme des lignes | C. Une fois par facteur |
|---|---|---|---|
| Principe | le score maximal de ses lignes | tous ses scores additionnés | chaque facteur compté une fois |
| Valeurs différentes | 9 | 20 | 11 |
| Trois premiers | B. Henry 10, C. Durand 10, E. Riou 9 | B. Henry 29, C. Durand 23, J. Masson 21 | B. Henry 12, C. Durand 11, J. Masson 10 |
| Avantage | déjà en place, simple | départage bien | chaque point s'explique par un fait |
| Défaut | ignore le cumul de facteurs, ex æquo | récompense le **nombre** d'accès : Gaspard Fleury monte avec 6 lignes pour 1 cumul | poids à justifier |

**Option retenue : C.** C'est la seule qui répond aux trois démonstrations visées : corréler des signaux,
expliquer le résultat, ordonner les actions. C'est la contribution
analytique du mémoire.

Niveaux retenus, et leur effet sur le lab avant les révocations :

| Niveau | Score | Personnes |
|---|---|---|
| Critique | 12 et plus, ou critique d'office | 4 |
| Élevé | 9 à 11 | 5 |
| Modéré | 6 à 8 | 19 |
| Faible | 5 et moins | 64 |

**Résultat du moteur** au 16/12, avant les révocations (effectifs ci-dessus, sur 92 identités). 9 révocations hors délai concernent
8 personnes. Risque résiduel inférieur au risque inhérent :

| Personne | Inhérent | Résiduel |
|---|---|---|
| Nicolas Aubert | 10 | 7 |
| Cecile Durand | 11 | 4 |
| David Fabre | 9 | 4 |
| Elodie Loiseau | 8 | 3 |
| Ancien Utilisateur02 | 6 | 3 |

Les causes : révocations vérifiées, retraits constatés par le relevé, et dérogation active de Nicolas Aubert.

**Limites à écrire dans le mémoire** : les poids sont des choix, repris de la campagne, et non des mesures ;
les seuils le sont aussi ; il n'existe pas encore d'historique par personne.

### 📉 Effet des corrections, mesuré

Les 9 révocations hors délai ont été appliquées dans l'AD le 16/12, puis l'annuaire relevé de nouveau
(`releves/2026-12-16-2`) : 13 révocations vérifiées, 2 en attente, aucune hors délai.

| | Critique | Élevé | Modéré | Faible | Hors délai |
|---|---|---|---|---|---|
| Avant | 4 | 5 | 19 | 64 | 9 |
| Après les révocations | 1 | 1 | 18 | 72 | 0 |
| Après `legacy-admin` | 0 | 1 | 18 | 73 | 0 |
| Après Jules Barre et Sabrina Lopes | 0 | 0 | 17 | 75 | 0 |
| Après 3 comptes partis | 0 | 0 | 14 | 78 | 0 |
| Après le compte de test | 0 | 0 | 13 | 79 | 0 |
| Après le passage en juste-à-temps | 0 | 0 | 12 | 80 | 0 |
| Après les 61 accès jamais revus | 0 | 0 | 9 | 83 | 0 |

`legacy-admin`, orphelin, a été retiré de son rôle puis désactivé (`releves/2026-12-16-3`, avec l'inventaire des
comptes désactivés).

Les délais suivis par le moteur ont alors signalé Jules Barre et Sabrina Lopes : un cumul SoD validé, à traiter les 29/11
et 03/12, toujours présent. Le retrait de `Comptabilite-Approbateur`, déjà décidé par la campagne, a été appliqué aux deux
(`releves/2026-12-16-4`) : 15 révocations vérifiées, aucune en attente, aucun délai dépassé.

Enfin, `former-employee`, `stagiaire-2023` et `old-user01` ont perdu leur dernier rôle et sont désactivés
(`releves/2026-12-16-5`) : leur risque tombe à zéro. Même résultat ensuite pour le compte de test `test-user`
(`releves/2026-12-16-6`). Le rôle d'administration
permanent d'`adm-cbonnin` est enfin remplacé par un accès juste-à-temps (`releves/2026-12-16-7`). La révocation par
défaut de la clôture a ensuite été appliquée à 61 accès jamais revus (`releves/2026-12-16-8`, 61 vérifiées), hors rôles
d'administration, comptes de service et dérogation. `old-user02`, dernier compte orphelin, déjà sans
rôle, est ensuite désactivé (`releves/2026-12-16-9`) : son risque résiduel tombe à zéro.

Le 19/12, la campagne 2 a été close : six retraits décidés par les responsables, approuvés par l'équipe IAM, puis appliqués
(`releves/2026-12-19-2`, tickets `REM-2026-084` à `089`). Le relevé compte 87 accès (93 avant) : 0 critique, 0 élevée,
8 modérées (9 avant), 84 faibles, aucune révocation hors délai. C'est le point « Campagne 2 » de l'historique.

## ⏰ Échéances de traitement

Le moteur date chaque niveau : `levelSince` est le relevé qui l'a établi, repris du résultat précédent tant que le niveau
ne change pas ; `dueDate` ajoute le délai (critique 2 jours, élevé 15, modéré 30) ; `delayOverdue` passe à vrai quand le
relevé traité est postérieur à l'échéance. Une aggravation ne repousse pas une échéance déjà fixée ; une amélioration
ouvre le délai du nouveau niveau.

`levelDueDate` garde cette échéance liée au niveau. `dueDate` retient la plus courte entre elle et celles des constats
encore ouverts (cumul SoD validé sans dérogation active, révocation décidée).

Les décisions prises après la campagne (`releves/sod-decisions.json` d'IAM-Access-Recertification) sont appliquées à la
date du relevé : la règle devient validée, la dérogation ramène le cumul à 1 point, et passé sa date de fin il redevient
entier et en retard.

## ✅ 6. Scénarios de test (Pester)

| | Situation | Attendu |
|---|---|---|
| A | accès validés, application non sensible | Faible |
| B | rôle d'administration sur application Très élevé, sans autre signal | score 5, Faible |
| C | cumul SoD critique sur application Très élevé | au moins Élevé avec un second facteur |
| D | compte dormant avec rôle d'administration | facteurs « compte » et « privilège » présents |
| E | plusieurs facteurs cumulés | score supérieur à chacun pris seul |
| F | dérogation active avec contrôle compensatoire | résiduel inférieur à l'inhérent |
| G | même fait vu par deux sources | compté une fois |
| H | `adm-x` et `x` | une seule personne |
| I | révocation vérifiée | résiduel en baisse, inhérent inchangé |

## 🎨 7. Couleurs et interface

Charte « néon » commune à AccessRisk, aux [KPI du programme](../docs/kpi.html) et à PilotIAM, reprise de la démo TrustPay : fond nuit, cyan, or, vert et **violet de marque**. Thème **sombre par défaut**, thème clair disponible (bouton en haut à droite). Un niveau de risque a toujours une couleur **et son libellé** : la couleur ne porte jamais l'information seule, et le violet est une couleur de marque, jamais un niveau.

| Élément | Sombre | Clair | Variable |
|---|---|---|---|
| Fond de page | ![](https://img.shields.io/badge/_-05060B?style=flat-square) `#05060B` | `#F3F6FB` | `--bg` |
| Cartes (verre) | `rgba(18, 24, 44, .62)` | `#FFFFFF` | `--card` |
| Menu latéral | ![](https://img.shields.io/badge/_-070B18?style=flat-square) `#070B18` | `#0B1330` | `--nav` |
| Cyan (actions, courbes, chiffre principal) | ![](https://img.shields.io/badge/_-00E5FF?style=flat-square) `#00E5FF` | `#0A7F95` | `--blue-bright` |
| **Violet de marque** (dégradé, filets, boutons) | ![](https://img.shields.io/badge/_-7A5CFF?style=flat-square) `#7A5CFF` | `#5B3FD6` | `--vio` |
| Vert (indicateur « bon ») | ![](https://img.shields.io/badge/_-2DFF9A?style=flat-square) `#2DFF9A` | `#0C7D4F` | `--teal` |
| Or (indicateur « à surveiller ») | ![](https://img.shields.io/badge/_-FFC857?style=flat-square) `#FFC857` | `#A86B00` | `--amber` |
| Texte, texte secondaire | `#E9F1FF`, `#9FB0CF` | `#0F172A`, `#475569` | `--ink`, `--ink-2` |
| Marque (dégradé) | `#00E5FF` → `#7A5CFF` | `#0A7F95` → `#5B3FD6` | `--brand` |

**Niveaux de risque.** La couleur vive sert aux graphiques (anneau, courbes, puces). Les étiquettes ont un fond translucide et un texte clair de la même teinte en thème sombre, un fond pâle et un texte foncé en thème clair, pour rester lisibles.

| Niveau | Sombre : graphiques | Sombre : étiquette (texte) | Clair : graphiques | Clair : étiquette (fond / texte) |
|---|---|---|---|---|
| Faible | ![](https://img.shields.io/badge/_-2DFF9A?style=flat-square) `#2DFF9A` | `#8DFFC8` | `#12A36A` | `#DCF7EA` / `#0B6B45` |
| Modéré | ![](https://img.shields.io/badge/_-FFC857?style=flat-square) `#FFC857` | `#FFDF9C` | `#E0960D` | `#FFF0CF` / `#7A4A00` |
| Élevé | ![](https://img.shields.io/badge/_-FF8A3D?style=flat-square) `#FF8A3D` | `#FFB98A` | `#E8601C` | `#FFE4D4` / `#A33C08` |
| Critique | ![](https://img.shields.io/badge/_-FF3B57?style=flat-square) `#FF3B57` | `#FF9FAE` | `#D8213F` | `#FDE0E5` / `#A3142B` |

**Autres références d'interface** : des indicateurs en grandes tuiles de verre à filet coloré (chiffre principal, détail en dessous) pour la vue globale ; une matrice et une répartition des risques pour l'écran d'analyse. Une matrice « probabilité × impact » ne sera pas reprise telle quelle : le lab ne mesure aucune probabilité. La matrice croise la criticité la plus haute des accès et le nombre d'autres facteurs.

**Cinq écrans** : Vue globale, Classement des identités, Fiche identité, Analyse, Remédiation.

- L'utilisatrice connectée est « Anne-Laure Simonnet ». Les profils à risque sont les personnes du lab **expérimental**.
- Tous les chiffres sont calculés. La courbe d'évolution garde le premier calcul puis le dernier relevé de chaque date ; elle n'est pas reconstituée.
- Style professionnel inspiré des outils du marché, sans reprendre la marque ni les écrans d'un éditeur.
## 🛣️ 8. Emplacement et étapes

AccessRisk est la page d'accueil du site (`docs/index.html` y renvoie). Le dashboard de pilotage devient les
« KPI du programme » (`docs/kpi.html`), avec les mêmes indicateurs et un lien de l'un à l'autre.

```
accessrisk/            moteur (PowerShell 5.1 et 7) et ce cahier
tests/AccessRisk.*     scénarios Pester
docs/accessrisk/       interface, identity-risk.json et history.json
```

L'interface s'ouvre depuis le disque (`docs/accessrisk/index.html`), sans serveur : le moteur écrit aussi
`identity-risk.js`, que la page charge. La page ne calcule aucun risque, elle présente ceux du moteur.

### 🔁 Mettre à jour après un nouveau relevé

1. Dans IAM-Access-Recertification, créer `releves/AAAA-MM-JJ/` (`AAAA-MM-JJ-2` pour un second relevé le même jour) avec `Audit_Direct.csv` et
   `Audit_ResolveNested.csv`, produits par l'audit de LDAP-App-Role-Audit (lecture seule). Si un compte a été
   désactivé, ajouter `Accounts_Inventory.csv` (logins désactivés seulement).
2. Vérifier les révocations contre ce relevé :

```powershell
$r = '.\releves\AAAA-MM-JJ'
.\Test-RemediationApplied.ps1 -AuditCsv "$r\Audit_ResolveNested.csv" -DirectAuditCsv "$r\Audit_Direct.csv" `
    -ExecutionLogCsv .\releves\Remediation_Execution_Log.csv -AsOf AAAA-MM-JJ -OutputCsv "$r\Remediation_Verification.csv"
```

3. Ici, lancer `.\accessrisk\Get-IdentityRisk.ps1` : il prend le relevé le plus récent et ajoute un point à
   `history.json` (ou, plus simple, `.\scripts\Update-Dashboards.ps1`, qui met aussi à jour les KPI).

1. ~~Choisir le calcul~~ : option C retenue.
2. ~~Rapprochement des identités~~ : fait, avec ses tests (`tests/AccessRisk.Identities.Tests.ps1`).
3. ~~Moteur, scénarios A à I, explications, `identity-risk.json`~~ : fait (`tests/AccessRisk.Engine.Tests.ps1`).
4. ~~Interface : vue globale, classement, fiche~~ : fait, thème sombre et affichage étroit compris.
5. ~~Analyse, remédiation~~ : fait.
6. ~~Mesurer l'effet des corrections~~ : fait, voir « Effet des corrections ».

## 🧾 Décisions

| Question | Décision | Date |
|---|---|---|
| Calcul A, B ou C | **C**, chaque facteur compté une fois | 16/12 |
| `legacy-admin` (orphelin, rôle d'administration) | **Critique** d'office | 16/12 |
| Révocation hors délai | **+2**, une fois par personne | 16/12 |
| Points et seuils de la section 5 | **confirmés** : critique à 12, élevé à 9, modéré à 6 | 16/12 |
| Délais de traitement par niveau ([pilotage par le risque](../README.md#-pilotage-par-le-risque)) | 48 h, 15 jours, 30 jours, campagne suivante | 16/12 |
