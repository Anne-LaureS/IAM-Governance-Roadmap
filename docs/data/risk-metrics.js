window.RISK_METRICS = {
  "generatedAt": "2026-12-16 11:21",
  "scope": {
    "applications": 21,
    "roles": 67,
    "people": 92,
    "privilegedPeople": 23
  },
  "asOf": "2026-11-28",
  "kpis": {
    "sodViolations": 21,
    "sodPeople": 20,
    "sodCritical": 10,
    "sodOverdue": 0,
    "sodPending": 7,
    "exceptionsActive": 1,
    "exceptionsExpired": 1,
    "revocationsOverdue": 0,
    "namingRate": 88.1,
    "privilegedNominative": 15,
    "leaversSlaRate": 50.0,
    "mfaRate": 80.0,
    "alibiRoles": 26,
    "alibiEmpty": 2,
    "alibiNearEmpty": 24,
    "riskAccounts": 7,
    "riskFindings": 8,
    "revocations": 15,
    "campaignLines": 177,
    "decidedPercent": 16.4
  },
  "campaign": {
    "approved": 14,
    "revoked": 15,
    "untreated": 148,
    "byCriticality": [
      {
        "criticality": "Très élevé",
        "count": 96,
        "frequency": "Semestrielle"
      },
      {
        "criticality": "Élevé",
        "count": 77,
        "frequency": "Semestrielle"
      },
      {
        "criticality": "Non sensible",
        "count": 4,
        "frequency": "Annuelle"
      }
    ],
    "review": {
      "reviewers": 39,
      "selfReviewAvoided": 29,
      "byPriority": [
        {
          "priority": "Haute",
          "count": 34,
          "decided": 25
        },
        {
          "priority": "Moyenne",
          "count": 28,
          "decided": 2
        },
        {
          "priority": "Basse",
          "count": 115,
          "decided": 2
        }
      ],
      "qualityFindings": 0,
      "qualityByType": [],
      "defaultRevocations": 88,
      "escalations": 60,
      "microCertPending": 2,
      "microCertLines": 2
    }
  },
  "remediation": {
    "byDue": [
      {
        "dueDate": "2026-12-13",
        "count": 12
      },
      {
        "dueDate": "2026-12-28",
        "count": 3
      }
    ],
    "overdue": 0,
    "verification": {
      "verifiedOn": "2026-12-16",
      "byStatus": [
        {
          "status": "Vérifiée",
          "count": 15
        }
      ],
      "verified": 15,
      "failed": 0,
      "items": [
        {
          "person": "Bastien Henry",
          "role": "CoreBanking-Admin",
          "ticket": "REM-2026-006",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Bastien Henry",
          "role": "Paiements-Validateur",
          "ticket": "REM-2026-007",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Cecile Durand",
          "role": "CoreBanking-Admin",
          "ticket": "REM-2026-005",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "David Fabre",
          "role": "Paiements-Validateur",
          "ticket": "REM-2026-001",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Elodie Loiseau",
          "role": "Tresorerie-BackOffice",
          "ticket": "REM-2026-002",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Enzo Riou",
          "role": "CoreBanking-Admin",
          "ticket": "REM-2026-008",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "hlemoine",
          "role": "ERP-Admin",
          "ticket": "REM-2026-009",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "jdupont",
          "role": "ERP-Utilisateur",
          "ticket": "REM-2026-010",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Julie Masson",
          "role": "KYC-Validateur",
          "ticket": "REM-2026-011",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "lrousseau",
          "role": "SIRH-Admin",
          "ticket": "REM-2026-012",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Maxime Chevalier",
          "role": "Credit-Decisionnaire",
          "ticket": "REM-2026-013",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Nicolas Aubert",
          "role": "Security-Admin",
          "ticket": "REM-2026-014",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Hugo Guerin",
          "role": "CRM-Lecture",
          "ticket": "REM-2026-003",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Jules Barre",
          "role": "Comptabilite-Approbateur",
          "ticket": "REM-2026-016",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        },
        {
          "person": "Sabrina Lopes",
          "role": "Comptabilite-Approbateur",
          "ticket": "REM-2026-017",
          "path": "—",
          "status": "Vérifiée",
          "detail": ""
        }
      ]
    }
  },
  "roleModel": {
    "criticality": [
      {
        "level": "Très élevé",
        "count": 7,
        "applications": "CoreBanking, Credit, ERP, KYC-LCBFT, Monetique, Paiements-SEPA, Tresorerie-Marches"
      },
      {
        "level": "Élevé",
        "count": 13,
        "applications": "Achats, Comptabilite, CRM, DevOps, Helpdesk, IAM-Portail, ITSM, Juridique, RH, Risques, SecOps, SIRH, Support-N3"
      },
      {
        "level": "Non sensible",
        "count": 1,
        "applications": "Marketing"
      }
    ],
    "iamTools": [
      {
        "application": "Bastion",
        "criticality": "Très élevé",
        "reason": "Bastion d'administration (Apache Guacamole) : sessions RDP sur le contrôleur de domaine, mot de passe injecté depuis le coffre ; attribue ou ouvre des accès : toutes les applications de l'annuaire, dont Très élevé (CoreBanking, Credit, ERP…) ; données sensibles"
      },
      {
        "application": "Coffre et JIT",
        "criticality": "Très élevé",
        "reason": "Accès juste-à-temps aux groupes à privilège et coffre des secrets des comptes de service et d'administration ; attribue ou ouvre des accès : toutes les applications de l'annuaire, dont Très élevé (CoreBanking, Credit, ERP…) ; données sensibles"
      },
      {
        "application": "midPoint",
        "criticality": "Très élevé",
        "reason": "Outil IGA : attribue et retire les rôles, écrit dans l'annuaire ; attribue ou ouvre des accès : toutes les applications de l'annuaire, dont Très élevé (CoreBanking, Credit, ERP…) ; données sensibles"
      },
      {
        "application": "Okta",
        "criticality": "Très élevé",
        "reason": "Fournisseur d'identité : SSO et MFA de midPoint, du bastion, de Wazuh et des applications du lab ; attribue ou ouvre des accès : midPoint, Bastion, Wazuh, CoreBanking, CRM, Marketing, dont Très élevé (Bastion, CoreBanking, midPoint) ; données sensibles"
      },
      {
        "application": "Wazuh",
        "criticality": "Élevé",
        "reason": "SIEM : journaux de sécurité de l'annuaire et d'Okta, alertes de contournement (RDP hors bastion, privilège hors JIT) ; données sensibles"
      }
    ],
    "families": [
      {
        "family": "Administration",
        "privilegeLevel": "Élevé",
        "count": 20
      },
      {
        "family": "Consultation",
        "privilegeLevel": "Faible",
        "count": 11
      },
      {
        "family": "Usage courant",
        "privilegeLevel": "Faible",
        "count": 11
      },
      {
        "family": "Approbation / validation",
        "privilegeLevel": "Élevé",
        "count": 7
      },
      {
        "family": "Création / saisie",
        "privilegeLevel": "Standard",
        "count": 6
      },
      {
        "family": "Exécution financière",
        "privilegeLevel": "Critique",
        "count": 3
      },
      {
        "family": "Contrôle / surveillance",
        "privilegeLevel": "Standard",
        "count": 2
      },
      {
        "family": "Pilotage métier",
        "privilegeLevel": "Standard",
        "count": 2
      },
      {
        "family": "Attribution des accès",
        "privilegeLevel": "Élevé",
        "count": 1
      },
      {
        "family": "Création de comptes",
        "privilegeLevel": "Élevé",
        "count": 1
      },
      {
        "family": "Déploiement / mise en production",
        "privilegeLevel": "Élevé",
        "count": 1
      },
      {
        "family": "Modification de données de référence",
        "privilegeLevel": "Élevé",
        "count": 1
      },
      {
        "family": "Test / technique",
        "privilegeLevel": "À qualifier",
        "count": 1
      }
    ],
    "naming": {
      "total": 67,
      "compliant": 59,
      "rate": 88.1,
      "issues": [
        {
          "application": "Credit",
          "role": "Credit-Legacy-Admin",
          "issues": "Rôle historique (Legacy) : à retirer ou à renommer",
          "suggestion": "Fusionner dans Credit-Admin (existe déjà)"
        },
        {
          "application": "DevOps",
          "role": "Dev-Admin",
          "issues": "Préfixe : attendu « DevOps-… »",
          "suggestion": "DevOps-Admin"
        },
        {
          "application": "DevOps",
          "role": "Dev-Standard",
          "issues": "Préfixe : attendu « DevOps-… »",
          "suggestion": "DevOps-Standard"
        },
        {
          "application": "ITSM",
          "role": "IT-Admin",
          "issues": "Préfixe : attendu « ITSM-… »",
          "suggestion": "ITSM-Admin"
        },
        {
          "application": "ITSM",
          "role": "IT-Standard",
          "issues": "Préfixe : attendu « ITSM-… »",
          "suggestion": "ITSM-Standard"
        },
        {
          "application": "Juridique",
          "role": "PAM-Privileged-Test",
          "issues": "Préfixe : attendu « Juridique-… » ; Rôle de test : à supprimer en production ; Description métier absente",
          "suggestion": ""
        },
        {
          "application": "Monetique",
          "role": "Monetique-Legacy-Operateur",
          "issues": "Rôle historique (Legacy) : à retirer ou à renommer",
          "suggestion": "Fusionner dans Monetique-Operateur (existe déjà)"
        },
        {
          "application": "SecOps",
          "role": "Security-Admin",
          "issues": "Préfixe : attendu « SecOps-… »",
          "suggestion": "SecOps-Admin"
        }
      ]
    },
    "owners": {
      "applications": 21,
      "withOwner": 21,
      "withBackup": 21,
      "fromCmdb": true,
      "tools": 5,
      "toolsWithOwner": 5,
      "toolsWithBackup": 5
    }
  },
  "privileged": {
    "examined": 32,
    "compliant": 14,
    "withRoles": 23,
    "nominative": 15,
    "dedicated": 7,
    "byFinding": [
      {
        "finding": "Compte nominatif avec privilège",
        "count": 15
      },
      {
        "finding": "Compte de test actif",
        "count": 2
      },
      {
        "finding": "Compte privilégié absent du catalogue",
        "count": 1
      }
    ],
    "items": [
      {
        "account": "acolas",
        "type": "Nominatif",
        "roles": "Dev-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "bcaron",
        "type": "Nominatif",
        "roles": "Support-N3-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "bhenry",
        "type": "Nominatif",
        "roles": "CoreBanking-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "cbenali",
        "type": "Nominatif",
        "roles": "Juridique-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "cdurand",
        "type": "Nominatif",
        "roles": "CoreBanking-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "eriou",
        "type": "Nominatif",
        "roles": "CoreBanking-Admin; Dev-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "fguillot",
        "type": "Nominatif",
        "roles": "Monetique-Admin; Risques-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "hlemoine",
        "type": "Nominatif",
        "roles": "ERP-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "jdupont",
        "type": "Nominatif",
        "roles": "Comptabilite-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "lbaron",
        "type": "Nominatif",
        "roles": "Security-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "lgaillard",
        "type": "Nominatif",
        "roles": "Helpdesk-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "lrousseau",
        "type": "Nominatif",
        "roles": "CRM-Admin; SIRH-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "mkaci",
        "type": "Nominatif",
        "roles": "IT-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "naubert",
        "type": "Nominatif",
        "roles": "IT-Admin; Security-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "rmoreau",
        "type": "Nominatif",
        "roles": "RH-Admin",
        "findings": "Compte nominatif avec privilège : créer un compte d'administration dédié"
      },
      {
        "account": "legacy-admin",
        "type": "Non catalogué",
        "roles": "CoreBanking-Admin",
        "findings": "Compte privilégié absent du catalogue"
      },
      {
        "account": "btest",
        "type": "Test",
        "roles": "",
        "findings": "Compte de test actif"
      },
      {
        "account": "svc-vault-test",
        "type": "Test",
        "roles": "",
        "findings": "Compte de test actif"
      }
    ]
  },
  "leavers": {
    "count": 2,
    "measured": 2,
    "withinSla": 1,
    "slaHours": 24,
    "rate": 50.0,
    "avgDelay": 31.3,
    "maxDelay": 59.8,
    "items": [
      {
        "account": "tdelaiok",
        "reason": "Fin de contrat",
        "eventDate": "2026-11-28 18:00",
        "disabledAt": "2026-11-28 20:47:00",
        "delayHours": 2.8,
        "slaRespected": "Oui"
      },
      {
        "account": "tdelaiko",
        "reason": "Rupture anticipée",
        "eventDate": "2026-11-26 09:00",
        "disabledAt": "2026-11-28 20:47:01",
        "delayHours": 59.8,
        "slaRespected": "Non"
      }
    ]
  },
  "bastion": {
    "sessions": 4,
    "compliant": 4,
    "recorded": 4,
    "breakGlass": 0,
    "directRdp": 0,
    "dcLogons": 8
  },
  "nhi": {
    "total": 13,
    "compliant": 7,
    "high": 3,
    "medium": 1,
    "disabled": 2,
    "byKind": [
      {
        "kind": "Compte de service de l'annuaire",
        "count": 7,
        "compliant": 3
      },
      {
        "kind": "Application de service Okta",
        "count": 4,
        "compliant": 4
      },
      {
        "kind": "Compte de test de l'annuaire",
        "count": 2,
        "compliant": 0
      }
    ],
    "items": [
      {
        "identity": "svc-backup",
        "kind": "Compte de service de l'annuaire",
        "risk": "Élevé",
        "findings": "Jamais utilisé",
        "reviewer": "Olivier Bourgeois"
      },
      {
        "identity": "svc-batch-sepa",
        "kind": "Compte de service de l'annuaire",
        "risk": "Élevé",
        "findings": "Jamais utilisé",
        "reviewer": "Marion Riviere"
      },
      {
        "identity": "svc-deploy",
        "kind": "Compte de service de l'annuaire",
        "risk": "Élevé",
        "findings": "Jamais utilisé",
        "reviewer": "Olivier Bourgeois"
      },
      {
        "identity": "svc-monitoring",
        "kind": "Compte de service de l'annuaire",
        "risk": "Moyen",
        "findings": "Jamais utilisé",
        "reviewer": "Stella Laporte"
      }
    ]
  },
  "mfa": {
    "checked": 5,
    "compliant": 4,
    "rate": 80.0,
    "items": [
      {
        "application": "Bastion",
        "criticality": "Très élevé",
        "required": "2FA",
        "policy": "Lab - MFA obligatoire",
        "effective": "2FA",
        "status": "Conforme",
        "weakRules": ""
      },
      {
        "application": "CoreBanking",
        "criticality": "Très élevé",
        "required": "2FA",
        "policy": "Lab - MFA obligatoire",
        "effective": "2FA",
        "status": "Conforme",
        "weakRules": ""
      },
      {
        "application": "CRM",
        "criticality": "Élevé",
        "required": "2FA",
        "policy": "Lab - Un seul facteur",
        "effective": "1FA",
        "status": "Non conforme",
        "weakRules": "Tout le monde : 1FA"
      },
      {
        "application": "Marketing",
        "criticality": "Non sensible",
        "required": "1FA",
        "policy": "Lab - Un seul facteur",
        "effective": "1FA",
        "status": "Conforme",
        "weakRules": ""
      },
      {
        "application": "midPoint",
        "criticality": "Très élevé",
        "required": "2FA",
        "policy": "Lab - MFA obligatoire",
        "effective": "2FA",
        "status": "Conforme",
        "weakRules": ""
      }
    ]
  },
  "sod": {
    "byRule": [
      {
        "rule": "Admin Coeur bancaire + Validateur Paiements",
        "count": 2
      },
      {
        "rule": "Paiements — Initiateur + Validateur (4 yeux)",
        "count": 2
      },
      {
        "rule": "Achats — Manager + Approbateur Comptabilité",
        "count": 1
      },
      {
        "rule": "Admin cross-métier — CRM + SIRH",
        "count": 1
      },
      {
        "rule": "Approbateur Comptabilité + Initiateur Paiements",
        "count": 1
      },
      {
        "rule": "Comptabilité — Admin Comptabilite + accès ERP",
        "count": 1
      },
      {
        "rule": "Crédit — Analyste + Décisionnaire",
        "count": 1
      },
      {
        "rule": "DevOps — Admin Dev + Admin Coeur bancaire (production)",
        "count": 1
      },
      {
        "rule": "ERP — Admin ERP + accès Comptabilite",
        "count": 1
      },
      {
        "rule": "ERP — Modification des tiers + Approbateur",
        "count": 1
      },
      {
        "rule": "IAM — Création de comptes + Approbateur des accès",
        "count": 1
      },
      {
        "rule": "IAM — Provisioning + Approbateur des accès",
        "count": 1
      },
      {
        "rule": "IT — Admin IT + Admin Sécurité",
        "count": 1
      },
      {
        "rule": "ITSM — Déploiement + Approbateur des changements",
        "count": 1
      },
      {
        "rule": "KYC — Analyste + Validateur",
        "count": 1
      },
      {
        "rule": "Opérateur Coeur bancaire + Validateur KYC",
        "count": 1
      },
      {
        "rule": "Risques — Admin + Analyste",
        "count": 1
      },
      {
        "rule": "SecOps — Admin Sécurité + Analyste",
        "count": 1
      },
      {
        "rule": "Trésorerie — Front-office + Back-office",
        "count": 1
      }
    ],
    "byLevel": [
      {
        "level": "Critique",
        "count": 10
      },
      {
        "level": "Élevé",
        "count": 11
      },
      {
        "level": "Modéré",
        "count": 0
      }
    ],
    "byCriticality": [
      {
        "criticality": "Très élevé",
        "count": 13
      },
      {
        "criticality": "Élevé",
        "count": 8
      },
      {
        "criticality": "Non sensible",
        "count": 0
      }
    ],
    "exceptions": {
      "active": 1,
      "expired": 1,
      "refused": 1
    },
    "violations": [
      {
        "person": "Bastien Henry",
        "rule": "Admin Coeur bancaire + Validateur Paiements",
        "access1": "CoreBanking:CoreBanking-Admin",
        "access2": "Paiements-SEPA:Paiements-Validateur",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Bastien Henry",
        "rule": "Paiements — Initiateur + Validateur (4 yeux)",
        "access1": "Paiements-SEPA:Paiements-Initiateur",
        "access2": "Paiements-SEPA:Paiements-Validateur",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Non recevable (règle Critique)",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Cecile Durand",
        "rule": "Admin Coeur bancaire + Validateur Paiements",
        "access1": "CoreBanking:CoreBanking-Admin",
        "access2": "Paiements-SEPA:Paiements-Validateur",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "David Fabre",
        "rule": "Paiements — Initiateur + Validateur (4 yeux)",
        "access1": "Paiements-SEPA:Paiements-Initiateur",
        "access2": "Paiements-SEPA:Paiements-Validateur",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Elodie Loiseau",
        "rule": "Trésorerie — Front-office + Back-office",
        "access1": "Tresorerie-Marches:Tresorerie-FrontOffice",
        "access2": "Tresorerie-Marches:Tresorerie-BackOffice",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Jules Barre",
        "rule": "Approbateur Comptabilité + Initiateur Paiements",
        "access1": "Comptabilite:Comptabilite-Approbateur",
        "access2": "Paiements-SEPA:Paiements-Initiateur",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Julie Masson",
        "rule": "Opérateur Coeur bancaire + Validateur KYC",
        "access1": "CoreBanking:CoreBanking-Operateur",
        "access2": "KYC-LCBFT:KYC-Validateur",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Maxime Chevalier",
        "rule": "Crédit — Analyste + Décisionnaire",
        "access1": "Credit:Credit-Analyste",
        "access2": "Credit:Credit-Decisionnaire",
        "level": "Critique",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-11-29",
        "overdue": false
      },
      {
        "person": "Sofia Brunet",
        "rule": "KYC — Analyste + Validateur",
        "access1": "KYC-LCBFT:KYC-Analyste",
        "access2": "KYC-LCBFT:KYC-Validateur",
        "level": "Critique",
        "status": "À valider",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      },
      {
        "person": "Lucie Gaillard",
        "rule": "IAM — Provisioning + Approbateur des accès",
        "access1": "IAM-Portail:IAM-Provisioning",
        "access2": "IAM-Portail:IAM-ApprobateurAcces",
        "level": "Critique",
        "status": "À valider",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      },
      {
        "person": "Enzo Riou",
        "rule": "DevOps — Admin Dev + Admin Coeur bancaire (production)",
        "access1": "DevOps:Dev-Admin",
        "access2": "CoreBanking:CoreBanking-Admin",
        "level": "Élevé",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Expirée le 2026-10-31",
        "dueDate": "2026-12-03",
        "overdue": false
      },
      {
        "person": "Gaspard Fleury",
        "rule": "ERP — Modification des tiers + Approbateur",
        "access1": "ERP:ERP-ModificationTiers",
        "access2": "ERP:ERP-Approbateur",
        "level": "Élevé",
        "status": "À valider",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      },
      {
        "person": "hlemoine",
        "rule": "ERP — Admin ERP + accès Comptabilite",
        "access1": "ERP:ERP-Admin",
        "access2": "Comptabilite:Comptabilite-Standard",
        "level": "Élevé",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-12-03",
        "overdue": false
      },
      {
        "person": "jdupont",
        "rule": "Comptabilité — Admin Comptabilite + accès ERP",
        "access1": "Comptabilite:Comptabilite-Admin",
        "access2": "ERP:ERP-Utilisateur",
        "level": "Élevé",
        "status": "Validée",
        "criticality": "Très élevé",
        "exception": "Aucune",
        "dueDate": "2026-12-03",
        "overdue": false
      },
      {
        "person": "Fabien Guillot",
        "rule": "Risques — Admin + Analyste",
        "access1": "Risques:Risques-Admin",
        "access2": "Risques:Risques-Analyste",
        "level": "Élevé",
        "status": "À valider",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      },
      {
        "person": "lrousseau",
        "rule": "Admin cross-métier — CRM + SIRH",
        "access1": "CRM:CRM-Admin",
        "access2": "SIRH:SIRH-Admin",
        "level": "Élevé",
        "status": "Validée",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "2026-12-03",
        "overdue": false
      },
      {
        "person": "Lucas Baron",
        "rule": "SecOps — Admin Sécurité + Analyste",
        "access1": "SecOps:Security-Admin",
        "access2": "SecOps:SecOps-Analyste",
        "level": "Élevé",
        "status": "À valider",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      },
      {
        "person": "Mehdi Kaci",
        "rule": "ITSM — Déploiement + Approbateur des changements",
        "access1": "ITSM:ITSM-Deploiement",
        "access2": "ITSM:ITSM-ApprobateurChangement",
        "level": "Élevé",
        "status": "À valider",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      },
      {
        "person": "Nicolas Aubert",
        "rule": "IT — Admin IT + Admin Sécurité",
        "access1": "ITSM:IT-Admin",
        "access2": "SecOps:Security-Admin",
        "level": "Élevé",
        "status": "Validée",
        "criticality": "Élevé",
        "exception": "Active jusqu'au 2027-04-30",
        "dueDate": "2027-04-30",
        "overdue": false
      },
      {
        "person": "Sabrina Lopes",
        "rule": "Achats — Manager + Approbateur Comptabilité",
        "access1": "Achats:Achats-Manager",
        "access2": "Comptabilite:Comptabilite-Approbateur",
        "level": "Élevé",
        "status": "Validée",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "2026-12-03",
        "overdue": false
      },
      {
        "person": "Zoe Petit",
        "rule": "IAM — Création de comptes + Approbateur des accès",
        "access1": "IAM-Portail:IAM-CreationComptes",
        "access2": "IAM-Portail:IAM-ApprobateurAcces",
        "level": "Élevé",
        "status": "À valider",
        "criticality": "Élevé",
        "exception": "Aucune",
        "dueDate": "",
        "overdue": false
      }
    ]
  },
  "alibi": [
    {
      "application": "Credit",
      "role": "Credit-Legacy-Admin",
      "members": 0,
      "signal": "Vide — aucun membre"
    },
    {
      "application": "Juridique",
      "role": "PAM-Privileged-Test",
      "members": 0,
      "signal": "Vide — aucun membre"
    },
    {
      "application": "Achats",
      "role": "Achats-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Comptabilite",
      "role": "Comptabilite-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Comptabilite",
      "role": "Comptabilite-Consultant",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Credit",
      "role": "Credit-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "CRM",
      "role": "CRM-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "CRM",
      "role": "CRM-Manager",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "ERP",
      "role": "ERP-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "ERP",
      "role": "ERP-Approbateur",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "ERP",
      "role": "ERP-ModificationTiers",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "ERP",
      "role": "ERP-Support",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Helpdesk",
      "role": "Helpdesk-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "IAM-Portail",
      "role": "IAM-CreationComptes",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Juridique",
      "role": "Juridique-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Juridique",
      "role": "Juridique-Standard",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "KYC-LCBFT",
      "role": "KYC-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Marketing",
      "role": "Marketing-Consultant",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Marketing",
      "role": "Marketing-Owner",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Monetique",
      "role": "Monetique-Legacy-Operateur",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Paiements-SEPA",
      "role": "Paiements-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "RH",
      "role": "RH-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Risques",
      "role": "Risques-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "SIRH",
      "role": "SIRH-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Support-N3",
      "role": "Support-N3-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    },
    {
      "application": "Tresorerie-Marches",
      "role": "Tresorerie-Admin",
      "members": 1,
      "signal": "Quasi-vide — 1 membre(s), à vérifier"
    }
  ],
  "accounts": {
    "bySignal": [
      {
        "signal": "Orphelin",
        "count": 4
      },
      {
        "signal": "Leaver encore actif",
        "count": 2
      },
      {
        "signal": "Désactivé avec accès",
        "count": 1
      },
      {
        "signal": "Dormant",
        "count": 1
      }
    ],
    "bySeverity": [
      {
        "severity": "Élevée",
        "count": 1
      },
      {
        "severity": "Moyenne",
        "count": 6
      },
      {
        "severity": "Faible",
        "count": 1
      }
    ],
    "items": [
      {
        "account": "legacy-admin",
        "name": "Legacy Admin (legacy-admin)",
        "signal": "Orphelin",
        "severity": "Élevée",
        "roles": "CoreBanking:CoreBanking-Admin",
        "detail": "Absent du référentiel RH - compte activé - 1 accès"
      },
      {
        "account": "old-user01",
        "name": "Ancien Utilisateur01 (old-user01)",
        "signal": "Désactivé avec accès",
        "severity": "Moyenne",
        "roles": "Credit:Credit-Consultation",
        "detail": "Compte désactivé - 1 accès conservé(s)"
      },
      {
        "account": "former-employee",
        "name": "Ancien Collaborateur (former-employee)",
        "signal": "Leaver encore actif",
        "severity": "Moyenne",
        "roles": "Monetique:Monetique-Legacy-Operateur | Paiements-SEPA:Paiements-Validateur",
        "detail": "Parti le 2024-01-31 - compte activé - 2 accès conservé(s)"
      },
      {
        "account": "stagiaire-2023",
        "name": "Stagiaire Conformite2023 (stagiaire-2023)",
        "signal": "Leaver encore actif",
        "severity": "Moyenne",
        "roles": "KYC-LCBFT:KYC-Consultation",
        "detail": "Parti le 2023-09-30 - compte activé - 1 accès conservé(s)"
      },
      {
        "account": "old-user01",
        "name": "Ancien Utilisateur01 (old-user01)",
        "signal": "Orphelin",
        "severity": "Moyenne",
        "roles": "Credit:Credit-Consultation",
        "detail": "Absent du référentiel RH - compte désactivé - 1 accès"
      },
      {
        "account": "old-user02",
        "name": "Ancien Utilisateur02 (old-user02)",
        "signal": "Orphelin",
        "severity": "Moyenne",
        "roles": "Paiements-SEPA:Paiements-Consultation",
        "detail": "Absent du référentiel RH - compte activé - 1 accès"
      },
      {
        "account": "test-user",
        "name": "Compte Test (test-user)",
        "signal": "Orphelin",
        "severity": "Moyenne",
        "roles": "CoreBanking:CoreBanking-Consultation",
        "detail": "Absent du référentiel RH - compte activé - 1 accès"
      },
      {
        "account": "compte-perso",
        "name": "compte-perso",
        "signal": "Dormant",
        "severity": "Faible",
        "roles": "",
        "detail": "Dernière connexion le 2026-04-29 (148 jours)"
      }
    ]
  },
  "history": [
    {
      "label": "Lab initial",
      "date": "2026-09-15",
      "source": "relevé dans l'historique git d'IAM-Access-Recertification (commit 0282773)",
      "applications": 8,
      "people": 21,
      "sodViolations": 3,
      "alibiRoles": 12,
      "campaignLines": 32,
      "revocations": 3,
      "riskAccounts": null,
      "namingRate": 100.0,
      "recomputed": {
        "namingRate": "recalculé le 2026-11-29 par scripts/Get-HistoricalReplay.ps1 : outil actuel sur les données du commit 0282773 (20 rôles sur 20)"
      },
      "unavailable": {
        "sodCritical": "règles sans niveau",
        "sodOverdue": "règles sans niveau",
        "privilegedNominative": "pas d'inventaire",
        "leaversSlaRate": "aucun départ horodaté",
        "mfaRate": "contrôle ultérieur",
        "riskAccounts": "pas d'inventaire"
      }
    },
    {
      "label": "Lab enrichi",
      "date": "2026-09-24",
      "source": "calculé par Get-RiskMetrics.ps1",
      "applications": 20,
      "people": 92,
      "sodViolations": 14,
      "alibiRoles": 24,
      "campaignLines": 166,
      "revocations": 15,
      "riskAccounts": 7,
      "namingRate": 86.9,
      "privilegedNominative": 15,
      "recomputed": {
        "namingRate": "recalculé le 2026-11-29 par scripts/Get-HistoricalReplay.ps1 : outils actuels sur les données du commit f65dd94 (53 rôles sur 61)",
        "privilegedNominative": "recalculé le 2026-11-29 par scripts/Get-HistoricalReplay.ps1 : outils actuels sur les données du commit f65dd94"
      },
      "unavailable": {
        "sodCritical": "règles sans niveau",
        "sodOverdue": "règles sans niveau",
        "leaversSlaRate": "aucun départ horodaté",
        "mfaRate": "contrôle ultérieur"
      }
    },
    {
      "label": "SoD qualifiée",
      "date": "2026-11-28",
      "source": "calculé par Get-RiskMetrics.ps1",
      "applications": 20,
      "people": 92,
      "sodViolations": 17,
      "sodCritical": 9,
      "sodOverdue": 0,
      "namingRate": 86.9,
      "privilegedNominative": 15,
      "leaversSlaRate": 50.0,
      "alibiRoles": 24,
      "campaignLines": 166,
      "revocations": 15,
      "riskAccounts": 7,
      "unavailable": {
        "mfaRate": "contrôle ultérieur"
      }
    },
    {
      "label": "Archétypes complets",
      "date": "2026-11-28",
      "source": "calculé par Get-RiskMetrics.ps1",
      "applications": 21,
      "people": 92,
      "sodViolations": 21,
      "sodCritical": 10,
      "sodOverdue": 0,
      "namingRate": 88.1,
      "privilegedNominative": 15,
      "leaversSlaRate": 50.0,
      "mfaRate": 80.0,
      "alibiRoles": 26,
      "campaignLines": 177,
      "revocations": 15,
      "riskAccounts": 7
    }
  ]
};
