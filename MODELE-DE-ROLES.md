# 🧩 Modèle de rôles

Ce document décrit le modèle de rôles commun aux outils du portfolio : comment un rôle est classé,
ce qui rend une application critique, quelles combinaisons de rôles sont interdites et qui décide
quoi. Chaque élément renvoie au fichier ou au script qui l'applique : le modèle n'est pas une
intention, il est exécuté.

Les exemples et les chiffres viennent du lab Active Directory du portfolio (22 applications,
70 rôles, 92 personnes, état du 20/12/2026). Toutes les données sont celles d'un lab expérimental.

## 🧱 1. Trois niveaux

| Niveau | Définition | Exemple | Stabilité |
|---|---|---|---|
| **Famille de rôles** | Regroupement fonctionnel transverse, indépendant d'une application | Approbation / validation | Stable : 13 familles |
| **Rôle applicatif** | Le rôle tel qu'il existe dans une application (un groupe de l'annuaire) | `Paiements-Validateur` | Évolue avec les applications : 70 rôles |
| **Attribution** | Une personne détient un rôle | `dfabre` détient `Paiements-Validateur` | Change à chaque mouvement : recertifiée |

Chaque rôle applicatif est rattaché à **exactement une famille**. C'est ce rattachement qui permet
d'appliquer les mêmes règles à toutes les applications, sans écrire une règle par rôle.

## 🗂 2. Familles de rôles

Référentiel : [`role-families.json`](https://github.com/Anne-LaureS/LDAP-App-Role-Audit/blob/main/role-families.json).
Rattachement proposé par `Get-RoleFamilyMapping.ps1`, à confirmer par le propriétaire de l'application.

| Famille | Niveau de privilège | Exigence de contrôle | Rôles du lab |
|---|---|---|---|
| Administration | Élevé | Compte d'administration dédié, revue renforcée | 21 |
| Exécution financière | Critique | Jamais cumulée avec l'approbation ou une autre étape du même flux ; aucune dérogation | 3 |
| Approbation / validation | Élevé | Jamais cumulée avec la création ou l'exécution qu'elle contrôle | 7 |
| Attribution des accès | Élevé | N'approuve jamais les demandes d'accès qu'elle exécute | 1 |
| Création de comptes | Élevé | N'approuve jamais les accès des comptes qu'elle crée | 1 |
| Modification de données de référence | Élevé | Ne valide jamais les opérations qui s'appuient sur les données qu'elle modifie | 1 |
| Déploiement / mise en production | Élevé | N'approuve jamais les changements qu'elle déploie | 1 |
| Création / saisie | Standard | Séparée de l'approbation et de l'exécution | 6 |
| Contrôle / surveillance | Standard | Indépendante de l'administration du périmètre contrôlé | 2 |
| Pilotage métier | Standard | Revue par le propriétaire de l'application | 2 |
| Consultation | Faible | Aucune règle de séparation en lecture seule | 12 |
| Usage courant | Faible | Recertification à la fréquence de l'application | 11 |
| Test / technique | À qualifier | Ne doit pas exister en production | 1 |

Un rôle qui n'entre dans aucune famille n'est pas ignoré : il est remonté « Non classé » pour
qualification et les mots-clés du référentiel sont complétés. Sur le lab, un seul : `HealthSide-Gestionnaire`,
à qualifier à la campagne de janvier 2027.

## 🎯 3. Criticité des applications

La criticité n'est pas saisie : elle découle de critères
([`Update-AppCriticality.ps1`](https://github.com/Anne-LaureS/IAM-Access-Recertification/blob/main/Update-AppCriticality.ps1)).

| Critère | Origine | Niveau atteint |
|---|---|---|
| Impact financier direct | déclaré par le métier | Très élevé |
| Obligation réglementaire forte (ex : LCB-FT) | déclaré par le métier | Très élevé |
| Données sensibles (personnelles, clients, juridiques) | déclaré par le métier | Élevé |
| Rôles de la famille Administration | détecté dans l'audit | Élevé |
| Règle de séparation des tâches validée | détecté dans le catalogue SoD | Élevé |
| Aucun critère | - | Non sensible |

La criticité fixe le rythme du contrôle :

| Criticité | Recertification | Correction d'un écart de campagne | Lab |
|---|---|---|---|
| Très élevé | semestrielle | 15 jours | 7 applications |
| Élevé | semestrielle | 30 jours (15 pour un rôle Admin) | 13 applications |
| Non sensible | annuelle | 30 jours | 1 application |

HealthSide, préparée le 20/12/2026 pour la campagne de janvier 2027, n'est pas encore classée : sa criticité
(Très élevé attendu, données de santé) sera établie à cette campagne.

**Outils d'administration des accès** (midPoint, bastion, coffre et JIT, Okta, Wazuh) : déclarés dans la CMDB à
part des applications métier, hors campagnes. Un outil qui attribue ou ouvre des accès hérite de la criticité la
plus haute de ce qu'il administre ; les autres sont classés sur leurs critères déclarés. Sur le lab : 4 outils
Très élevé, Wazuh (lecture seule, données sensibles) Élevé. Cette criticité fixe le MFA exigé par Okta.

## 🚫 4. Combinaisons interdites (séparation des tâches)

Un **archétype** oppose deux familles ; il s'applique à toute application qui expose un rôle de chaque
côté. Référentiel : [`sod-archetypes.json`](https://github.com/Anne-LaureS/IAM-Access-Recertification/blob/main/sod-archetypes.json).

| Archétype | Familles opposées | Niveau proposé |
|---|---|---|
| A1 Créer vs Approuver | Création / saisie vs Approbation / validation | Critique |
| A2 Attribuer un accès vs Approuver la demande | Attribution des accès vs Approbation / validation | Critique |
| A3 Modifier une donnée de référence vs Valider | Modification de données de référence vs Approbation / validation | Élevé |
| A4 Administrer vs Contrôler | Administration vs Contrôle / surveillance | Élevé |
| A5 Déployer vs Approuver le changement | Déploiement / mise en production vs Approbation / validation | Élevé |
| A6 Payer vs Approuver | Exécution financière vs Approbation / validation | Critique |
| A7 Créer des comptes vs Approuver les accès | Création de comptes vs Approbation / validation | Élevé |
| N2 Administrer vs Exécuter | Administration vs Exécution financière ou Création / saisie | Élevé |
| N3 Initier vs Clôturer un même flux | Exécution financière vs Exécution financière | Élevé |

Les archétypes produisent des **candidates**, pas des règles. Une règle validée nomme deux rôles
précis et porte un niveau :

| Niveau | Délai de traitement d'une violation | Dérogation |
|---|---|---|
| Critique | 1 jour | jamais |
| Élevé | 5 jours | possible : datée, avec mesure compensatoire et approbateurs |
| Modéré | 15 jours (application Très élevé) ou 30 jours | possible |

Contrôle **a posteriori** : `Find-SoDViolations.ps1` à chaque campagne. Contrôle **préventif** : dans la
plateforme IGA (midPoint), un nouveau cumul est soumis à approbation au lieu d'être appliqué. Le
blocage pur a été testé puis écarté : il rend impossible toute opération sur un compte déjà en
violation, y compris sa désactivation.

## 🔤 5. Convention de nommage

Un rôle s'appelle `<Préfixe application>-<Fonction>`, la fonction appartenant à une liste fermée
(`Admin`, `Validateur`, `Consultation`…) et le préfixe pouvant être un code court déclaré dans un
dictionnaire de correspondance. Un nom lisible est la condition d'une recertification qui ait un sens :
le valideur doit comprendre ce qu'il approuve. Contrôle : `Test-RoleNamingConvention.ps1`
([LDAP-App-Role-Audit](https://github.com/Anne-LaureS/LDAP-App-Role-Audit)) ; lab : 61 rôles conformes
sur 70.

## 🔑 6. Comptes à privilèges

- Un rôle de la famille **Administration** se porte sur un **compte d'administration dédié** (`adm-…`),
  jamais sur le compte de tous les jours (messagerie, navigation).
- Un privilège temporaire s'accorde **juste-à-temps** : durée maximale, approbateur distinct du
  bénéficiaire et de celui qui accorde, révocation automatique à l'expiration.
- Chaque compte d'administration ou de service est **catalogué**, avec un propriétaire.

Contrôles : `Grant-JitAccess.ps1` et `Get-PrivilegedAccountReview.ps1`
([IAM-JIT-PAM](https://github.com/Anne-LaureS/IAM-JIT-PAM)). Lab, au dernier relevé (19/12/2026) : 12 comptes
nominatifs détiennent un rôle Admin, sur 18 comptes privilégiés (15 sur 23 dans l'audit d'origine).

## 🔄 7. Cycles de vie

**Un rôle**

```
Audit de l'annuaire -> rattachement proposé à une famille -> qualification par le propriétaire
  -> catalogue (famille, niveau de privilège, nom conforme) -> recertification périodique -> retrait
```

Un rôle non confirmé, vide ou historique est retiré du catalogue : il ne reste pas en attente.

**Une règle de séparation des tâches**

```
Candidate (archétype) -> À valider (violations remontées, sans délai) -> Validée (délais et dérogations)
```

**Une attribution**

| Évènement | Ce que fait le modèle |
|---|---|
| Arrivée | Rôles de base du département (`department-group-mapping.json`) : jamais un rôle des familles Administration ou Approbation, qui se demandent à part |
| Changement de poste | Rôles de l'ancien département retirés, ceux du nouveau ajoutés et tout autre accès applicatif signalé « à revoir » |
| Départ | Tous les accès retirés, compte désactivé ; preuve horodatée (auteur, motif, délai depuis l'évènement RH, cible 24 h) |
| Campagne | Chaque attribution revue à la fréquence de son application ; révocations avec échéance |

## 👥 8. RACI

| Activité | RSSI | Équipe IAM | Propriétaire d'application | Manager | Métier / RH |
|---|---|---|---|---|---|
| Définir les familles et les archétypes | A | R | C | I | C |
| Rattacher un rôle à une famille | I | R | A | I | - |
| Déclarer les critères de criticité | C | R | A | I | C |
| Valider une règle de séparation des tâches | A | R | C | I | C |
| Accorder une dérogation | A | C | R | C | - |
| Décider en campagne (garder / retirer) | I | C | A/R | R | - |
| Approuver un accès à privilège | C | R | A | C | - |
| Revue annuelle du modèle | A | R | C | I | C |

A : approuve ; R : réalise ; C : consulté ; I : informé.

## 🧩 9. Où le modèle est appliqué

| Élément | Fichier ou script | Dépôt |
|---|---|---|
| Familles de rôles | `role-families.json`, `Get-RoleFamilyMapping.ps1` | LDAP-App-Role-Audit |
| Convention de nommage | `naming-convention.json`, `Test-RoleNamingConvention.ps1` | LDAP-App-Role-Audit |
| Criticité | `app-criteria.json`, `Update-AppCriticality.ps1`, `app-criticality.json` | IAM-Access-Recertification |
| Archétypes et candidates | `sod-archetypes.json`, `Find-CandidateSoDRules.ps1` | IAM-Access-Recertification |
| Règles, violations, dérogations | `sod-rules.json`, `sod-exceptions.json`, `Find-SoDViolations.ps1` | IAM-Access-Recertification |
| Contrôle préventif | `Set-MidpointSoDPolicies.ps1` | IAM-Access-Recertification (midpoint-lab) |
| Campagnes et échéances | `New-CertificationCampaign.ps1`, `Complete-CertificationCampaign.ps1` | IAM-Access-Recertification |
| Arrivées, mouvements, départs | `Update-Mover.ps1`, `Disable-Leaver.ps1` | IAM-JML-Lifecycle |
| Comptes à privilèges | `jit-policy.json`, `Grant-JitAccess.ps1`, `Get-PrivilegedAccountReview.ps1` | IAM-JIT-PAM |
| Indicateurs | `scripts/Get-RiskMetrics.ps1`, [KPI du programme](https://anne-laures.github.io/IAM-Governance-Roadmap/kpi.html) | IAM-Governance-Roadmap |

## 🚧 10. Limites

- Le rattachement à une famille se fait par mots-clés : il propose, le propriétaire décide.
- Les critères métier de criticité (impact financier, réglementaire, données sensibles) sont déclarés :
  aucun outil ne peut les déduire de l'annuaire.
- L'annuaire du lab n'enregistre presque aucune date de connexion : la dormance des comptes y est peu
  mesurable.
