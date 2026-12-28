# 🧭 IAM Governance Roadmap

![IAM](https://img.shields.io/badge/IAM-Program%20Governance-0d1117?style=for-the-badge)
![PMO](https://img.shields.io/badge/Pilotage-Programme-6e40c9?style=for-the-badge)
![Compliance](https://img.shields.io/badge/Compliance-SoD%20%7C%20Audit-0078D4?style=for-the-badge)
[![Licence MIT](https://img.shields.io/badge/Licence-MIT-0d1117?style=for-the-badge)](LICENSE)
[![Tests](https://img.shields.io/github/actions/workflow/status/Anne-LaureS/IAM-Governance-Roadmap/tests.yml?branch=main&style=for-the-badge&label=Tests%205.1%20%C2%B7%207&logo=githubactions&logoColor=white)](https://github.com/Anne-LaureS/IAM-Governance-Roadmap/actions/workflows/tests.yml)

Le volet pilotage du portfolio IAM : comment un programme de gouvernance des accès se
construit et se pilote en entreprise, phase par phase : avec, pour chaque phase, l'outillage
technique réellement construit et testé pour la livrer (pas une maquette théorique).

🧩 **[Modèle de rôles](MODELE-DE-ROLES.md)**, familles de rôles, criticité des applications, combinaisons interdites, cycles de vie et RACI : le modèle commun à tous les outils, avec le fichier ou le script qui applique chaque élément.

🧑‍💼 **PilotIAM** (dépôt séparé, `PilotIAM`), le cockpit qui relie ce programme à ses deux publics : le **responsable d'application**, qui décide (file de décisions classée par **gain de risque**, mesuré par le moteur AccessRisk rejoué sans l'accès concerné) et l'**équipe IAM**, qui pilote (où retirer du risque, qui relancer) et qui dispose d'une page « Preuve » comparant les ordres de traitement (par gain, par priorité de campagne, au hasard). Il ne refait pas AccessRisk ni les KPI : il y renvoie et réutilise leurs exports et ceux des autres dépôts, sans rien recalculer à la main.

## 🛡️ AccessRisk : Identity Risk Intelligence

**[Ouvrir la démo en ligne](https://anne-laures.github.io/IAM-Governance-Roadmap/)**

AccessRisk évalue chaque **identité** ; les [KPI du programme](#-kpi-du-programme), plus bas, mesurent l'avancement d'ensemble. Il croise les signaux déjà
produits par les outils du portfolio pour répondre à trois questions : qui est à risque, pourquoi et par quoi
commencer.

```mermaid
%%{init: {"flowchart":{"wrappingWidth":200}}}%%
flowchart LR
  S["Campagne, cumuls SoD,<br/>comptes à risque, privilèges,<br/>mobilités, relevé de l'annuaire"]:::gov
  R["Normalize-Identities.ps1<br/>une personne,<br/>tous ses comptes"]:::gov
  M["Get-IdentityRisk.ps1<br/>score expliqué,<br/>actions recommandées"]:::gov
  V["✅ Une liste de priorités<br/>où chaque point<br/>a sa source"]:::value
  S --> R --> M --> V
  classDef value fill:#ffffff,stroke:#1f2328,stroke-width:2px,color:#1f2328
  classDef gov fill:#e2e8f0,stroke:#475569,stroke-width:2px,color:#1f2328
```

![AccessRisk, vue globale](screenshots/accessrisk-vue-globale.png)

**Une fiche explique le score** : les facteurs, leurs points, le fichier d'où vient chacun et les actions à mener. Ici après la campagne 2 (Bastien Henry, dont le cumul SoD a été levé par une révocation) : 11 points de risque inhérent, 0 de risque résiduel.

![AccessRisk, fiche d'une identité](screenshots/accessrisk-fiche-identite.png)

**La détection complète la fiche.** Quand [CTI Board](https://github.com/Anne-LaureS/Identity-Threat-Intelligence-Lab) a une alerte sur un compte de l'identité, la fiche l'affiche avec sa priorité. Elle ne change pas le score : un compte jugé à faible risque sur ses droits peut porter une alerte à traiter en premier.

![AccessRisk, fiche avec une alerte de détection](screenshots/accessrisk-fiche-alerte.png)

**Une identité à risque porte son échéance et son décideur.** Ici un délai dépassé.

![AccessRisk, identité hors délai](screenshots/accessrisk-fiche-echeance.png)

**Le classement** filtre par niveau, facteur ou application.

![AccessRisk, classement des identités](screenshots/accessrisk-identites.png)

**La remédiation** met les actions dans l'ordre, avec leur décideur, leur échéance et leur retard.

![AccessRisk, plan de remédiation](screenshots/accessrisk-remediation.png)

**L'analyse montre ce qui pèse le plus** : facteurs dominants, applications concernées, matrice.

![AccessRisk, analyse des risques](screenshots/accessrisk-analyse.png)

Sous la courbe, la **série des campagnes** : un point par campagne close (lignes décidées, taux de traitement, score de risque, cumuls SoD, scellement), lu dans `mesures/Campaign_Metrics.csv` d'IAM-Access-Recertification. Un point est écrit à la clôture et ne change plus.

### 📉 Avant / après : l'effet des corrections

Ce que la démo mettait en tête a été corrigé dans l'AD du lab le 16/12/2026, en sept temps, avec un nouveau relevé
de l'annuaire après chacun ; une huitième étape s'y ajoute le 19/12/2026 avec la campagne 2. Personnes du lab expérimental.

| Sur 92 identités, après chaque étape | Critiques | Élevées | Modérées | Faibles | Révocations hors délai | Accès dans l'annuaire |
|---|---|---|---|---|---|---|
| Au départ | 4 | 5 | 19 | 64 | 9 | 171 |
| 1. Les 9 révocations en retard | 1 | 1 | 18 | 72 | 0 | 162 |
| 2. `legacy-admin` | 0 | 1 | 18 | 73 | 0 | 161 |
| 3. Jules Barre et Sabrina Lopes | 0 | 0 | 17 | 75 | 0 | 159 |
| 4. Trois comptes de personnes parties | 0 | 0 | 14 | 78 | 0 | 156 |
| 5. Le compte de test | 0 | 0 | 13 | 79 | 0 | 155 |
| 6. Passage en juste-à-temps | 0 | 0 | 12 | 80 | 0 | 154 |
| 7. 61 accès jamais revus | 0 | 0 | 9 | 83 | 0 | 93 |
| 8. Campagne 2 : 6 retraits décidés (19/12) | **0** | **0** | **8** | **84** | **0** | **87** |

1. Les 9 révocations hors délai, avec [`Invoke-Revocation.ps1`](https://github.com/Anne-LaureS/IAM-Access-Recertification/blob/main/Invoke-Revocation.ps1).
2. Le compte orphelin `legacy-admin`, retiré de son rôle d'administration puis désactivé, avec
   [`Disable-OrphanAccount.ps1`](https://github.com/Anne-LaureS/IAM-Access-Recertification/blob/main/Disable-OrphanAccount.ps1).
3. Les deux cumuls SoD dont le délai de traitement était dépassé, levés en appliquant sans attendre le retrait déjà
   décidé (`Invoke-Revocation.ps1 -Person`).
4. Trois comptes de personnes parties qui gardaient un accès sur une application très sensible (`former-employee`,
   `stagiaire-2023`, `old-user01`) : rôle retiré et compte désactivé.
5. Un compte de test resté actif, sans propriétaire, avec un accès à `CoreBanking` (`test-user`) : même traitement.
6. Un rôle d'administration permanent sur `CoreBanking` (`adm-cbonnin`), remplacé par un accès
   [juste-à-temps](https://github.com/Anne-LaureS/IAM-JIT-PAM#-remplacer-un-privil%C3%A8ge-permanent) : le besoin reste
   servi, le privilège ne dure plus.
7. 61 accès que personne n'avait revus sur des applications très sensibles ou à privilège : la révocation par défaut
   prévue à la clôture de la campagne, appliquée aux utilisateurs courants puis vérifiée ligne par ligne. Les rôles
   d'administration, les comptes de service et l'accès sous dérogation en sont exclus. Contrepartie : 12 rôles métier
   n'ont plus de titulaire tant qu'un accès n'est pas redemandé.
8. Les 6 retraits décidés par les responsables pendant la campagne 2 (19/12/2026), approuvés par l'équipe IAM puis
   appliqués (REM-2026-084 à REM-2026-089), dont 5 cumuls SoD de la campagne levés. Un modéré de moins, 6 accès de moins, relevé du
   19/12 (`releves/2026-12-19-2`). Ce point s'ajoute à la courbe : elle suit désormais le départ, le dernier relevé du 16/12 et celui du 19/12 et gagnera un point à chaque relevé d'une nouvelle date.

![AccessRisk avant les révocations](screenshots/accessrisk-vue-avant-revocations.png)

```powershell
.\accessrisk\Get-IdentityRisk.ps1   # lit IAM-Access-Recertification et IAM-JIT-PAM, clonés à côté ; puis ouvrir docs\accessrisk\index.html
```

**Limites :** le score aide à décider, ce n'est pas une probabilité de compromission. Les seuils (12, 9, 6) et le poids d'une
révocation en retard (+2) sont des choix assumés, pas des mesures. Un relevé est pris par campagne ou par mois : la page affiche toujours le tableau « Au départ / Aujourd'hui » et la courbe s'y ajoute dès qu'il y a deux dates de relevé (le départ, puis le dernier relevé de chaque date). Le
calcul, ses options et les décisions sont dans le [cahier de conception](accessrisk/CONCEPTION.md).

## 🗺️ En un coup d'œil

Le risque traité (en rouge), ce que fait le dépôt, ce qu'il apporte. Une couleur par dépôt, la même dans tout le portfolio.

```mermaid
%%{init: {"themeVariables":{"fontSize":"20px"},"flowchart":{"wrappingWidth":220,"rankSpacing":8,"nodeSpacing":10,"padding":3}}}%%
flowchart LR
  R["❓ Un programme IAM piloté<br/>à l'intuition : avancement<br/>et risques non mesurés"]:::risk
  REC["🔁 Recertification<br/>SoD, campagnes, NHI"]:::rec
  AUD["🔍 Audit des rôles<br/>nommage"]:::aud
  JML["🔄 JML<br/>départs sous 24 h"]:::jml
  PAM["⏱️ JIT-PAM<br/>privilèges, bastion"]:::pam
  OK["🔑 Okta<br/>MFA par criticité"]:::okta
  PI["🎛️ PilotIAM<br/>décider par le gain de risque"]:::pilot
  G["Get-RiskMetrics.ps1<br/>aucune saisie manuelle"]:::gov
  D["AccessRisk et KPI<br/>en ligne, historique"]:::gov
  P["Phases, RACI,<br/>comité de pilotage"]:::gov
  V["✅ Chaque décision du comité<br/>s'appuie sur un indicateur<br/>recalculé depuis le lab"]:::value
  R --> REC & AUD & JML & PAM & OK
  REC & AUD & JML & PAM & OK --> G
  G --> D --> P --> V
  D --> PI --> V
  classDef risk fill:#fee2e2,stroke:#dc2626,stroke-width:2px,color:#7f1d1d
  classDef value fill:#ffffff,stroke:#1f2328,stroke-width:2px,color:#1f2328
  classDef aud fill:#ccfbf1,stroke:#0d9488,stroke-width:2px,color:#1f2328
  classDef rec fill:#dcfce7,stroke:#16a34a,stroke-width:2px,color:#1f2328
  classDef jml fill:#fef9c3,stroke:#ca8a04,stroke-width:2px,color:#1f2328
  classDef pam fill:#ffedd5,stroke:#ea580c,stroke-width:2px,color:#1f2328
  classDef okta fill:#dbeafe,stroke:#2563eb,stroke-width:2px,color:#1f2328
  classDef pilot fill:#e4dcff,stroke:#7a5cff,stroke-width:2px,color:#1f2328
  classDef gov fill:#e2e8f0,stroke:#475569,stroke-width:2px,color:#1f2328
```

## 🗂️ Structure du repo

```text
IAM-Governance-Roadmap/
├── .github/                             # CI GitHub Actions (tests 5.1 et 7) (1 fichier)
├── accessrisk/                          # moteur AccessRisk (risque par identité)
│   ├── data/                            # table d'identités normalisée (1 fichier)
│   ├── CONCEPTION.md                    # conception du moteur et de ses facteurs
│   ├── Get-IdentityRisk.ps1             # calcule le risque de chaque identité et son historique
│   └── Normalize-Identities.ps1         # réunit les sources en une table d'identités
├── docs/                                # site publié (GitHub Pages) : KPI et AccessRisk (14 fichiers)
├── screenshots/                         # captures du README (11 fichiers)
├── scripts/                             # scripts des KPI du programme
│   ├── Get-HistoricalReplay.ps1         # rejoue l'historique git pour les premiers instantanés
│   ├── Get-RiskMetrics.ps1              # calcule les indicateurs et l'historique des instantanés
│   ├── Update-Dashboards.ps1            # met à jour les deux tableaux de bord d'un coup (dernier relevé, dernière campagne)
│   └── Update-ReadmeMetrics.ps1         # reporte les chiffres publiés dans les badges et le camembert du README
├── tests/                               # tests Pester
│   ├── AccessRisk.Engine.Tests.ps1      # moteur de risque : facteurs, niveaux, résultats publiés
│   ├── AccessRisk.Identities.Tests.ps1  # table d'identités et relevés
│   ├── Freshness.Tests.ps1              # tableaux de bord à jour du dernier relevé et de la dernière campagne
│   ├── Metrics.Tests.ps1                # indicateurs recalculés depuis les dépôts
│   └── Quality.Tests.ps1                # analyse statique de tous les scripts (PSScriptAnalyzer)
├── LICENSE                              # Licence MIT
├── MODELE-DE-ROLES.md                   # modèle de rôles métier et techniques
├── PSScriptAnalyzerSettings.psd1        # réglages de l'analyse statique
└── README.md                            # ce document : roadmap, gouvernance, KPI
```

## 📋 Résumé exécutif

Sans gouvernance IAM structurée, une organisation accumule des accès non maîtrisés : personne
ne sait avec certitude qui a accès à quoi, les cumuls d'accès incompatibles (séparation des
tâches) passent inaperçus jusqu'à un audit et le départ ou le changement de poste d'un
collaborateur ne se traduit pas systématiquement par la révocation de ses accès. C'est un
risque de sécurité, un point de non-conformité récurrent en audit et une charge manuelle
croissante pour l'IT.

Ce programme referme cette boucle en 5 phases : **savoir** qui a accès à quoi, **décider** ce
qui doit changer, **exécuter** ce changement automatiquement, **maîtriser dans le temps** les
accès à privilège et **fiabiliser** la porte d'entrée (authentification) sur laquelle tout le
reste s'appuie.

## 🗺️ Vue d'ensemble

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#dbeafe","primaryTextColor":"#1f2328","primaryBorderColor":"#93c5fd","lineColor":"#8c959f","cScale0":"#e2e8f0","cScale1":"#e2e8f0","cScale2":"#ccfbf1","cScale3":"#dcfce7","cScale4":"#fef9c3","cScale5":"#ffedd5","cScale6":"#dbeafe","cScale7":"#e4dcff","cScaleLabel0":"#1f2328","cScaleLabel1":"#1f2328","cScaleLabel2":"#1f2328","cScaleLabel3":"#1f2328","cScaleLabel4":"#1f2328","cScaleLabel5":"#1f2328","cScaleLabel6":"#1f2328","cScaleLabel7":"#1f2328"}}}%%
mindmap
  root((Programme IAM))
    Cadrage
      IAM-Governance-Roadmap<br/>modèle de rôles, phases et RACI,<br/>AccessRisk par identité,<br/>KPI du programme
    Visibilité
      LDAP-App-Role-Audit<br/>audit des rôles, familles,<br/>convention de nommage
    Gouvernance
      IAM-Access-Recertification<br/>SoD, recertification, révocations<br/>vérifiées, identités non humaines
      midPoint, outil IGA<br/>SoD native, certification,<br/>révocation appliquée dans l'AD
      CMDB de lab<br/>catalogue des applications,<br/>propriétaires, relances par courrier
    Automatisation
      IAM-JML-Lifecycle<br/>joiner / mover / leaver,<br/>micro-certification des movers
    PAM
      IAM-JIT-PAM<br/>accès juste-à-temps, coffre,<br/>alerte Wazuh si hors JIT
      Bastion Apache Guacamole<br/>sessions RDP enregistrées,<br/>Okta + MFA, alerte Wazuh si contourné
    Authentification
      Okta-SSO-Debug-Lab<br/>SSO, MFA par criticité,<br/>connexion à midPoint
      AD-LDAP-Bind-Debug-Lab<br/>diagnostic AD / LDAP
      Kubernetes-Kind-HA-Lab<br/>haute disponibilité K8s, SIEM Wazuh :<br/>RDP hors bastion, journal Okta
    Décision
      PilotIAM, dépôt séparé<br/>cockpit : gain de risque de chaque<br/>décision, demande puis approbation IAM
      CTI Board, dépôt séparé<br/>alertes de détection classées<br/>par compte à traiter en premier
```

## 🛣️ Roadmap en phases

| Phase | Objectif | Livrable technique | Sortie de phase |
|---|---|---|---|
| **0. Cadrage** | Obtenir un sponsor (RSSI/DSI), définir le périmètre pilote, formaliser les premières règles SoD avec le métier | - | Sponsor identifié, périmètre pilote validé, 1<sup>ère</sup> règle SoD écrite avec un propriétaire d'application |
| **1. Visibilité** | Savoir qui a accès à quoi, sans supposition | [LDAP-App-Role-Audit](https://github.com/Anne-LaureS/LDAP-App-Role-Audit) | Export d'audit couvrant 100% du périmètre pilote |
| **2. Gouvernance** | Détecter les cumuls à risque, nettoyer les rôles inutilisés, faire arbitrer les propriétaires d'accès | [IAM-Access-Recertification](https://github.com/Anne-LaureS/IAM-Access-Recertification) | 1<sup>ère</sup> campagne de recertification bouclée, violations SoD ramenées à zéro sur le pilote |
| **3. Automatisation** | Ne plus dépendre d'une action manuelle pour créer, modifier ou couper un accès | [IAM-JML-Lifecycle](https://github.com/Anne-LaureS/IAM-JML-Lifecycle) | Cycle Joiner/Mover/Leaver exécuté sans intervention manuelle sur le périmètre pilote |
| **4. PAM** | Maîtriser les accès à privilège dans la durée (accès temporaire), les secrets partagés (stockage, rotation) et les sessions d'administration (bastion) | [IAM-JIT-PAM](https://github.com/Anne-LaureS/IAM-JIT-PAM), bastion Apache Guacamole | Accès juste-à-temps opérationnel + au moins un secret de compte de service géré (stocké, retiré, tourné) + administration du contrôleur de domaine uniquement par le bastion, sessions enregistrées |
| **5. Authentification** | Fiabiliser et documenter le diagnostic de la porte d'entrée, moderne et legacy | [Okta-SSO-Debug-Lab](https://github.com/Anne-LaureS/Okta-SSO-Debug-Lab), [AD-LDAP-Bind-Debug-Lab](https://github.com/Anne-LaureS/AD-LDAP-Bind-Debug-Lab) | Runbooks de debug adoptés par le support N2, temps de résolution d'incident d'auth réduit |
| **6. Pilotage continu** | Maintenir la gouvernance dans la durée, pas juste au lancement | Comité de pilotage + KPIs (voir plus bas), [AccessRisk](#️-accessrisk--identity-risk-intelligence) et le cockpit **PilotIAM** (dépôt séparé) | Cycle de recertification récurrent, KPIs suivis en continu |

Les phases 1 à 3 sont séquentielles (chacune dépend des données produites par la précédente) ;
les phases 4 et 5 sont mobilisables en parallèle dès le cadrage, puisqu'elles ne dépendent pas
de l'audit d'accès.

## 👥 Gouvernance du programme

**RACI simplifié** (le RACI détaillé, activité par activité, est dans le [modèle de rôles](MODELE-DE-ROLES.md#-8-raci)) **:**

| Rôle | Responsabilité |
|---|---|
| RSSI | Arbitrage final, priorisation, déblocage des ressources |
| Propriétaires d'application | Décision Approve/Revoke en campagne de recertification, validation des règles SoD de leur périmètre |
| Équipe IAM | Pilotage du planning, animation du comité, reporting KPIs, exécution technique (audit, campagnes, JML, debug auth) |
| Audit / Conformité | Contrôle indépendant, exploitation des KPIs pour les constats d'audit |

**Comité de pilotage** : cadence mensuelle recommandée. L'ordre du jour commence par le risque :

1. Identités critiques et élevées ([AccessRisk](https://anne-laures.github.io/IAM-Governance-Roadmap/)) : qui, pourquoi,
   quelle action, quel responsable.
2. Délais dépassés et révocations hors délai.
3. Dérogations actives et expirées : les risques acceptés.
4. Avancement de phase et KPI du programme, campagnes de recertification en cours et à venir.
5. Incidents d'authentification notables et décisions à arbitrer (ex : nouvelle règle SoD proposée).

## 🎯 Pilotage par le risque

Le programme ne se pilote pas au nombre de tâches faites mais au risque qui reste. AccessRisk donne à chaque identité un
niveau ; chaque niveau impose un délai et un décideur.

| Niveau (score) | Délai de traitement | Qui décide | Traitement attendu |
|---|---|---|---|
| Critique (12 et plus, ou compte orphelin avec rôle d'administration) | **48 heures** | RSSI | retirer l'accès ou désactiver le compte |
| Élevé (9 à 11) | **15 jours** | propriétaire de l'application | retirer, ou déroger avec contrôle compensatoire |
| Modéré (6 à 8) | **30 jours** | propriétaire de l'application | corriger ou justifier |
| Faible (5 et moins) | campagne suivante | responsable hiérarchique | revue normale |

- **Objectif :** aucune identité critique à chaque comité.
- **Délais :** ils courent à partir du relevé qui établit le niveau. Ils s'ajoutent à ceux de chaque constat (cumul SoD,
  révocation décidée : [modèle de rôles](MODELE-DE-ROLES.md)) ; le plus court l'emporte.
- **Accepter un risque :** seulement par une dérogation écrite, datée, avec un contrôle compensatoire. Une règle SoD
  Critique n'est pas dérogeable. Une dérogation expirée ne compte plus.
- **Escalade :** un délai dépassé remonte au RSSI et s'inscrit au comité.
- **Preuve :** une action n'est close que lorsqu'un nouveau relevé de l'annuaire la constate.

```mermaid
%%{init: {"flowchart":{"wrappingWidth":200}}}%%
flowchart LR
  M["📏 Mesurer<br/>relevé de l'annuaire,<br/>score par identité"]:::gov
  D["⚖️ Décider<br/>délai et décideur<br/>selon le niveau"]:::gov
  C["🔧 Corriger<br/>retrait, désactivation<br/>ou dérogation"]:::gov
  V["✅ Vérifier<br/>nouveau relevé,<br/>risque recalculé"]:::value
  M --> D --> C --> V --> M
  classDef value fill:#ffffff,stroke:#1f2328,stroke-width:2px,color:#1f2328
  classDef gov fill:#e2e8f0,stroke:#475569,stroke-width:2px,color:#1f2328
```

**Première boucle sur le lab (16/12/2026) :** les identités critiques sont passées de 4 à 0 et les élevées de 5 à 0
([avant / après](#-avant--après--leffet-des-corrections)). AccessRisk a ensuite signalé **2 identités hors délai** : Jules
Barre et Sabrina Lopes, dont un cumul SoD validé était à traiter les 29/11 et 03/12, alors que le retrait décidé n'était
dû que le 28/12. Le retrait a été appliqué le 16/12 et vérifié par un nouveau relevé : **plus aucun délai dépassé**.

**Accepter un risque, exemple :** Fabien Guillot garde son cumul Admin + Analyste sur `Risques`. La règle a été validée
et une dérogation accordée jusqu'au 31/03/2027, avec une revue mensuelle par la suppléante. Son risque passe de 10
(inhérent, Élevé) à 7 (résiduel, Modéré) : il reste à traiter avant le 03/01/2027 pour ses rôles d'administration.

![AccessRisk, identité sous dérogation](screenshots/accessrisk-fiche-derogation.png)

**Suivi dans AccessRisk :** chaque identité au-dessus de « Faible » porte son échéance et son décideur, visibles sur sa
fiche et dans « Remédiation ». Le délai est déclaré dépassé quand un relevé postérieur à l'échéance trouve encore le même
risque. Une aggravation ne repousse jamais une échéance déjà fixée. L'échéance d'un cumul SoD validé ou d'une
révocation décidée l'emporte quand elle est plus courte, même pour un risque faible.

**Limites :** ces délais sont une règle de gouvernance proposée pour le lab. Le dépassement n'est constaté qu'à un
nouveau relevé, avec une date au jour près (48 heures comptent pour deux jours) et AccessRisk ne relance personne.
Les neuf relevés du 16/12 démontrent la boucle ; le suivi dans la durée se fait ensuite avec un relevé par campagne (19/12, puis chaque mois).

## 📊 Indicateurs (KPIs)

| Indicateur | Source |
|---|---|
| Identités par niveau de risque et évolution d'un relevé à l'autre | `docs/accessrisk/identity-risk.json` et `history.json` (AccessRisk) |
| Identités critiques et élevées, avec leurs facteurs et l'action recommandée | `docs/accessrisk/identity-risk.json` (AccessRisk) |
| Nombre de violations SoD détectées / résolues | `SoD_Violations.csv` (IAM-Access-Recertification), suivi d'une campagne à l'autre |
| Violations SoD par niveau (Critique, Élevé, Modéré) et par criticité de l'application ; violations hors délai ; règles « À valider » | `SoD_Violations.csv` : colonnes `Level`, `AppCriticality`, `DueDate`, `Status` |
| Dérogations SoD actives et expirées | `SoD_Violations.csv` : colonne `Exception` (dérogations de `sod-exceptions.json`) |
| Lignes de campagne par criticité d'application et fréquence de revue (semestrielle / annuelle) | `CertificationCampaign.csv` : colonnes `AppCriticality`, `ReviewFrequency` |
| Révocations par échéance (15 ou 30 jours) et révocations hors délai | `Remediation_Actions.csv` : colonne `DueDate` |
| Comptes dormants, orphelins, leavers encore actifs, désactivés avec accès | `Dormant_Accounts.csv` (IAM-Access-Recertification) |
| Nombre de rôles "alibi" identifiés / nettoyés | `Alibi_Roles_Candidates.csv` (IAM-Access-Recertification) |
| Taux de complétion d'une campagne de recertification | Lignes traitées (Approve/Revoke) ÷ total, dans le résumé de `Complete-CertificationCampaign.ps1` |
| Qualité de la revue : lignes de priorité Haute décidées, auto-revues évitées, constats (auto-revue, cumul SoD maintenu, approbation systématique…), révocations par défaut et escalades prévues à la clôture, micro-certifications des movers en cours | `CertificationCampaign.csv` (colonnes `Priority`, `ReviewerRole`), `Review_Quality.csv`, `Untreated_Actions.csv`, `micro-certifications/*.csv` (IAM-Access-Recertification) |
| Volume d'accès révoqués par campagne | `Remediation_Actions.csv` (IAM-Access-Recertification) |
| Révocations vérifiées dans un nouvel audit de l'annuaire : vérifiées, en attente, hors délai, échecs (déclarées faites mais accès toujours présent) | `Remediation_Verification.csv` (IAM-Access-Recertification) |
| Criticité des applications (Très élevé, Élevé, Non sensible), déduite de critères | `app-criticality.json` (IAM-Access-Recertification) |
| Applications avec un propriétaire et un suppléant identifiés | `app-owners.json`, régénéré depuis la CMDB par `Sync-FromCmdb.ps1` (IAM-Access-Recertification) |
| Rôles par famille et par niveau de privilège | `Role_Family_Mapping.csv` (LDAP-App-Role-Audit) |
| Taux de rôles conformes à la convention de nommage, écarts et noms suggérés | `Naming_Convention_Report.csv` (LDAP-App-Role-Audit) |
| Comptes à privilèges : rôle Admin sur compte nominatif, hors catalogue, de test actifs | `Privileged_Account_Review.csv` (IAM-JIT-PAM) |
| Sessions d'administration par le bastion : conformes (ticket valide, enregistrées), accès de secours, RDP sur le DC hors bastion | `bastion-lab/Bastion_Session_Audit.csv` (IAM-JIT-PAM) |
| Identités non humaines conformes à leur politique (propriétaire, secret récent et sous coffre, usage, déclaration ; jetons et applications de service Okta) et à risque élevé | `nhi/NHI_Review.csv` (IAM-Access-Recertification) |
| Départs désactivés dans les 24 h suivant l'évènement RH, délai moyen et maximum | `sample-data/Leaver_Evidence.csv` (IAM-JML-Lifecycle) |
| Applications dont la politique d'authentification Okta exige le MFA attendu par leur criticité | `mfa-par-criticite/sample-data/Okta_Mfa_Compliance.csv` (Okta-SSO-Debug-Lab) |
| Volume de Joiners/Movers/Leavers traités, taux de succès | `JML_Run_Report.csv` (IAM-JML-Lifecycle) |
| Nombre d'accès à privilège actifs / expirés, durée moyenne accordée | `JIT_Access_Ledger.csv` (IAM-JIT-PAM) |
| Nombre de retraits de secrets, fréquence de rotation | `Vault_Checkout_Ledger.csv`, `LastRotated` dans `Vault.json` (IAM-JIT-PAM) |
| Couverture des scénarios de panne d'authentification documentés | Nombre de scénarios du runbook (`procedure-debug-bind.md`, `procedure-debug-sso.md`) effectivement adoptés par le support |

**Snapshots du pilote**, cinq instantanés : le lab initial, le lab enrichi, le même lab avec des règles
SoD qualifiées, puis avec les rôles qui donnent un exemple réel à chaque archétype SoD, enfin la campagne 2
close (19/12/2026). Jusqu'aux « Archétypes complets », chaque écart s'explique par un changement de périmètre
ou de règles ; à partir de la campagne 2, un instantané par campagne mesure l'évolution dans le temps.

![SoD Violations](https://img.shields.io/badge/Violations%20SoD-3-orange?style=for-the-badge)
![SoD Critique](https://img.shields.io/badge/dont%20Critique-0-b4302a?style=for-the-badge)
![Rôles alibi](https://img.shields.io/badge/R%C3%B4les%20alibi-43-0d1117?style=for-the-badge)
![Accès révoqués](https://img.shields.io/badge/Acc%C3%A8s%20r%C3%A9voqu%C3%A9s-97-0d1117?style=for-the-badge)
![JML succès](https://img.shields.io/badge/JML%20lab%20initial-100%25-2ea44f?style=for-the-badge)
![MFA](https://img.shields.io/badge/MFA%20par%20criticit%C3%A9-4%2F5%20conformes-007DC1?style=for-the-badge&logo=okta&logoColor=white)
![Bastion](https://img.shields.io/badge/Sessions%20bastion-4%2F4%20conformes-2ea44f?style=for-the-badge)
![Identités non humaines](https://img.shields.io/badge/Identit%C3%A9s%20non%20humaines-7%2F13%20conformes-orange?style=for-the-badge)

Les 4 premiers badges portent sur l'instantané « Campagne 2 » (19/12/2026, SoD, décisions et révocations de cette campagne) ; le badge JML porte sur
l'échantillon du lab initial (6 lignes traitées, 6 succès).

| Indicateur | Lab initial | Lab enrichi | SoD qualifiée | Archétypes complets | Campagne 2 |
|---|---|---|---|---|---|
| Applications auditées | 8 | 20 | 20 | 21 | 21 |
| Personnes distinctes | 21 | 92 | 92 | 92 | 92 |
| Violations SoD (en cours) | 3 | 14 | 17 | 21 | 3 (sur 21 relevées, 18 levées) |
| dont Critique | - ¹ | - ¹ | 9 | 10 | 0 |
| SoD hors délai (au 28/11/2026) | - ¹ | - ¹ | 0 | 0 | 1 (au 19/12/2026) |
| Rôles conformes à la convention de nommage | 100 % (20 sur 20) * | 86,9 % (53 sur 61) * | 86,9 % (53 sur 61) | 88,1 % (59 sur 67) | 87,1 % (61 sur 70, avec HealthSide) |
| Rôle Admin sur un compte nominatif | - ² | 15 * | 15 (sur 23) | 15 (sur 23) | 12 (sur 18) |
| Départs désactivés sous 24 h | - ³ | - ³ | 1 sur 2 | 1 sur 2 (délai moyen 31,3 h, maximum 59,8 h) | 1 sur 2 |
| Applications Okta avec le MFA exigé par leur criticité | - ⁴ | - ⁴ | - ⁴ | 4 sur 5 (80 %) | 4 sur 5 (80 %) |
| Candidats rôles alibi | 12 | 24 | 24 | 26 | 43 ⁵ |
| Lignes de la campagne | 32 | 166 | 166 | 177 | 173 |
| Révocations produites | 3 | 15 | 15 | 15 | 97 (6 décidées, 91 par défaut) |
| Comptes à risque (dormants, orphelins, leavers actifs, désactivés avec accès) | - ² | 7 | 7 | 7 | 1 ⁵ |

\* Recalculé a posteriori : les outils actuels rejoués sur les données de l'époque, extraites de l'historique git ([`scripts/Get-HistoricalReplay.ps1`](scripts/Get-HistoricalReplay.ps1), qui vérifie d'abord que le périmètre reconstitué redonne celui publié).

Non mesurable à cette date : ¹ les règles SoD n'avaient pas encore de niveau (le leur attribuer aujourd'hui serait une reconstruction) ; ² pas encore d'inventaire des comptes ni de registre des comptes techniques ; ³ aucun départ horodaté ; ⁴ contrôle du MFA introduit après cet instantané (les politiques Okta de l'époque n'ont pas été relevées).

⁵ Lu dans le relevé de l'annuaire du 19/12/2026, comme les cumuls SoD et les révocations. Rôles alibi : recherchés dans
l'audit de ce relevé, dont 24 vidés ou réduits par les révocations de la campagne (à redemander si le besoin existe,
sinon à supprimer). Comptes à risque : les 7 comptes signalés au départ sont suivis ; 6 sont désactivés et sans accès,
reste `compte-perso` (dormant). Les instantanés précédents gardent les constats de l'audit d'origine.

Les 3 violations de plus de l'instantané « SoD qualifiée » viennent de 3 règles ajoutées au statut
« À valider » (KYC, Risques, SecOps). Les 4 de plus d'« Archétypes complets » viennent des 4 archétypes
qui n'avaient pas d'exemple (attribuer un accès, créer des comptes, modifier une donnée de référence,
déployer, chacun contre l'approbation) : une application `IAM-Portail` et 6 rôles ont été créés dans le
lab, avec un cumul de démonstration par archétype. Toutes ces violations sont remontées sans échéance
tant que leur règle n'est pas validée. Aucune violation validée n'est hors délai au 28/11/2026. Au 19/12/2026,
une l'est (Mehdi Kaci, échéance du 03/12/2026) et une dérogation est active (Fabien Guillot, jusqu'au 31/03/2027).
Le contrôle MFA par criticité n'existe que depuis le dernier instantané : sur les 5 applications
déclarées dans Okta, dont la connexion à midPoint et au bastion d'administration (Très élevé, deux facteurs), CRM (Élevé)
n'exige qu'un facteur, un écart volontaire pour vérifier que le contrôle le détecte.

Répartition de la campagne de l'instantané « Campagne 2 » (173 lignes, 19/12/2026) :

```mermaid
%%{init: {"theme":"base","themeVariables":{"pie1":"#17bfa0","pie2":"#f85c6f","pie3":"#f89c18","pieTitleTextColor":"#6e7781","pieSectionTextColor":"#1f2328","pieLegendTextColor":"#6e7781","pieStrokeColor":"#ffffff","pieOuterStrokeColor":"#ffffff","pieStrokeWidth":"2px","pieOpacity":"1"}}}%%
pie title Décisions de la campagne 2
    "Approuvé (37)                                                                           " : 37
    "Révoqué (6)                                                                           " : 6
    "Non traité (130)                                                                           " : 130
```

La campagne 2 est close et scellée (19/12/2026). Les décisions ont été saisies dans le cockpit PilotIAM : 43 lignes sur 173
sont décidées (24,9 %) et les 130 non traitées suivent la règle de clôture (91 révocations par défaut, échues à 15 ou 30 jours,
et 39 escalades). La campagne 1, close le 28/11, comptait 177 lignes dont 148 non traitées. Détail des
anomalies attendues et de l'outil qui doit chacune les trouver :
[`Lab_ANOMALIES.md`](https://github.com/Anne-LaureS/IAM-JML-Lifecycle/blob/main/sample-data/Lab_ANOMALIES.md).

## 📈 KPI du programme

Les KPIs ci-dessus sont calculés automatiquement et affichés dans un tableau de bord statique :
[`docs/kpi.html`](docs/kpi.html), sans dépendance externe (HTML, CSS et JavaScript), avec mode
sombre et une version tableau de chaque graphique.

![KPI du programme](screenshots/dashboard-access-risk.png)

La même série figure en bas de la page KPI. Un mois de plus, un point de plus : aucun point ancien ne bouge.

![KPI, série des campagnes](screenshots/kpi-serie-campagnes.png)

**[Voir les KPI en ligne](https://anne-laures.github.io/IAM-Governance-Roadmap/kpi.html)**

**Chaîne de production, sans saisie manuelle :**

```
IAM-Access-Recertification (CSV)
+ LDAP-App-Role-Audit, IAM-JIT-PAM, IAM-JML-Lifecycle, Okta-SSO-Debug-Lab (facultatifs)
    --> scripts/Get-RiskMetrics.ps1 --> docs/data/risk-metrics.js --> docs/kpi.html
```

**Après chaque relevé ou clôture de campagne, une seule commande met tout à jour** : `.\scripts\Update-Dashboards.ps1`. Elle retrouve seule le dernier relevé et la dernière campagne d'IAM-Access-Recertification, relance AccessRisk puis les KPI et date l'instantané « Campagne N » du relevé. Les instantanés précédents (l'état « Au départ ») ne sont jamais écrasés. Le test `Freshness.Tests.ps1` fait échouer la CI si les données publiées ne correspondent pas au dernier relevé ou à la dernière campagne : un tableau de bord périmé ne passe plus.

```powershell
.\scripts\Update-Dashboards.ps1                        # tout mettre à jour d'un coup (recommandé)
..\IAM-Access-Recertification\Invoke-Cycle.ps1 -Menu   # relevé, campagne ou clôture puis tableaux de bord
.\scripts\Get-RiskMetrics.ps1                        # recalcule les indicateurs depuis ..\IAM-Access-Recertification
.\scripts\Get-RiskMetrics.ps1 -SnapshotLabel "T+1 mois" # ajoute un instantané à l'historique
```

- **Sources :** `SoD_Violations.csv`, `Alibi_Roles_Candidates.csv`, `Dormant_Accounts.csv`,
  `CertificationCampaign.csv`, `Remediation_Actions.csv`, `Review_Quality.csv`, `Untreated_Actions.csv`, `Remediation_Verification.csv` (celui du dernier relevé daté, `releves/`),
  `app-criticality.json` et l'audit des rôles
  (IAM-Access-Recertification), plus, s'ils sont présents dans les dépôts voisins,
  `Role_Family_Mapping.csv` et `Naming_Convention_Report.csv` (LDAP-App-Role-Audit, `-RoleAuditPath`) et
  `nhi/NHI_Review.csv` (revue des identités non humaines), `Privileged_Account_Review.csv` et `bastion-lab/Bastion_Session_Audit.csv` (IAM-JIT-PAM, `-PamPath`), `sample-data/Leaver_Evidence.csv`
  (IAM-JML-Lifecycle, `-JmlPath`) et `Okta_Mfa_Compliance.csv` (Okta-SSO-Debug-Lab, `-OktaPath`) : tous produits par les outils du portfolio. Aucun chiffre n'est
  saisi à la main.
- **Historique :** `docs/data/history.json` garde un instantané par libellé. Le « lab initial » a été
  relevé dans l'historique git d'IAM-Access-Recertification (commit du 15/09) ; le « lab enrichi »,
  « SoD qualifiée », « Archétypes complets » et « Campagne 2 » sont calculés par le script. Les premiers
  instantanés ne forment pas une tendance (le périmètre et les règles changent) ; depuis la campagne 2, chaque
  campagne ajoute un instantané à la même table.
- **Échéances :** la date de l'instantané (`-SnapshotDate`) sert de date de référence. Une violation SoD
  validée ou une révocation dont l'échéance est antérieure est comptée « hors délai ». Les colonnes de
  qualification (niveau, criticité, dérogation, échéance) sont facultatives : avec un ancien
  `SoD_Violations.csv` qui ne les a pas, le dashboard affiche la vue d'origine.
- **Consulter le dashboard :** en ligne sur **https://anne-laures.github.io/IAM-Governance-Roadmap/kpi.html**
  (GitHub Pages, publié depuis `main` / `/docs`), ou en local en ouvrant `docs/kpi.html`.

**Ce que ce dashboard ne couvre pas, volontairement :** les indicateurs de couverture du programme
(applications avec SSO ou provisioning) et le suivi de
l'exécution JML (temps moyen, matériel non restitué) ne sont produits par aucun outil du portfolio ;
les afficher reviendrait à les inventer. Le délai de traitement des départs, lui, est
couvert : il vient du registre de preuve de `Disable-Leaver.ps1`, publié en exemple après deux départs
réels traités dans le lab (un dans la cible de 24 h, un hors cible). Le calcul se lance à la main
avec la commande ci-dessus ; GitHub Actions vérifie à chaque modification que les données publiées
en sont exactement le résultat (voir Tests).

**Ordre d'affichage.** À effectif égal, les éléments d'un graphique (règles SoD, familles de rôles,
constats, signaux) sont classés par nom, comparé octet par octet sans accents ni casse ; les gravités
des comptes à risque vont de la plus haute à la plus basse. Ni l'ordre de
`Group-Object` ni celui de `Sort-Object` à égalité ne sont les mêmes sous Windows PowerShell 5.1 et
sous PowerShell 7 : sans cette règle, le dashboard changerait d'ordre selon la machine qui le calcule.

## ✅ Tests

Chaque push et chaque pull request lancent les tests ([`tests/`](tests/), Pester) sous **Windows
PowerShell 5.1 et sous PowerShell 7**, avec les cinq dépôts sources récupérés à côté de celui-ci.

| Fichier | Ce qu'il vérifie |
|---|---|
| [`Freshness.Tests.ps1`](tests/Freshness.Tests.ps1) | Les tableaux de bord publiés portent sur le dernier relevé et la dernière campagne d'IAM-Access-Recertification, gardent l'état « Au départ » et concordent entre eux ; correction : `.\scripts\Update-Dashboards.ps1` |
| [`Metrics.Tests.ps1`](tests/Metrics.Tests.ps1) | Les indicateurs recalculés à partir des dépôts reproduisent exactement `docs/data` (hors heure de génération) et laissent l'historique intact ; la page charge le même contenu que le JSON ; **le README ne contredit pas les données** : badges (violations SoD, dont Critique, rôles alibi, accès révoqués, MFA par criticité, sessions du bastion), camembert de la campagne et dernier instantané de l'historique |
| [`Quality.Tests.ps1`](tests/Quality.Tests.ps1) | Analyse statique (PSScriptAnalyzer) des scripts, zéro avertissement avec les réglages de [`PSScriptAnalyzerSettings.psd1`](PSScriptAnalyzerSettings.psd1) et encodage UTF-8 avec BOM |
| [`AccessRisk.Identities.Tests.ps1`](tests/AccessRisk.Identities.Tests.ps1) | Le rapprochement des comptes en identités : comptes d'administration, références inconnues, comptes non humains |
| [`AccessRisk.Engine.Tests.ps1`](tests/AccessRisk.Engine.Tests.ps1) | Les scénarios de calcul du risque et la reproduction à l'identique de `docs/accessrisk` depuis les dépôts voisins |

```powershell
Install-Module Pester -RequiredVersion 6.2.0 -Scope CurrentUser -SkipPublisherCheck
Install-Module PSScriptAnalyzer -RequiredVersion 1.25.0 -Scope CurrentUser
Invoke-Pester .\tests   # dépôts sources clonés à côté de celui-ci
```

## ⚠️ Risques & dépendances

- **Qualité des données sources** : l'audit (phase 1) ne vaut que ce que vaut l'annuaire, un
  schéma LDAP mal documenté ou incohérent (rencontré réellement lors du branchement AD dans
  LDAP-App-Role-Audit) retarde toute la suite.
- **Adoption par les propriétaires d'application** : une campagne de recertification sans
  réponse des propriétaires (`Decision` resté vide) ne produit aucune remédiation : la
  gouvernance dépend de leur engagement, pas seulement de l'outillage.
- **Dérive du périmètre "de test" vers la production** : les comptes/règles de démonstration
  doivent rester cloisonnés (leçon directement tirée d'IAM-JML-Lifecycle et
  AD-LDAP-Bind-Debug-Lab, où mélanger comptes de test et comptes réels a été une source
  d'erreurs concrètes pendant les phases pilotes).
- **Disponibilité du support N2** pour s'approprier les runbooks d'authentification : un
  runbook non adopté n'accélère aucune résolution d'incident.

---

Le détail technique de chaque phase (scripts, tests réels, bugs trouvés et corrigés) vit dans
le README de son repo respectif : ce document reste au niveau pilotage.

---

## 📜 Licence

Publié sous licence [MIT](LICENSE) © 2026 Anne-LaureS : réutilisation libre, à condition de conserver la
mention de copyright. Fourni « tel quel », sans garantie.
