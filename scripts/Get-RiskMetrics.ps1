<#
.SYNOPSIS
    Calcule les indicateurs du dashboard « Access Risk » à partir des sorties réelles d'IAM-Access-
    Recertification, et les écrit en JSON pour la page du dashboard.

.DESCRIPTION
    Aucune saisie manuelle : tous les chiffres viennent des CSV produits par les outils du portfolio.

      SoD_Violations.csv          violations de séparation des tâches (avec niveau, statut, criticité
                                  de l'application, dérogation et échéance si présents)
      Alibi_Roles_Candidates.csv  rôles vides ou quasi-vides (constats d'origine ; recherchés de nouveau dans
                                  l'audit du dernier relevé daté, releves\AAAA-MM-JJ[-n], s'il existe)
      Dormant_Accounts.csv        comptes dormants, orphelins, leavers actifs, désactivés avec accès (constats
                                  d'origine ; chacun suivi au dernier relevé : traité quand le compte y est
                                  désactivé et sans plus aucun accès)
      CertificationCampaign.csv   campagne de recertification (colonne Decision ; Priority, ReviewerRole si présentes)
      Review_Quality.csv, Untreated_Actions.csv   qualité de la revue, règle de clôture (facultatifs)
      Remediation_Verification.csv  révocations vérifiées dans un nouvel audit de l'annuaire (facultatif)
      Remediation_Actions.csv     accès à révoquer
      sample-data\LDAP_Applications_Roles_Audit.csv   audit des rôles (périmètre : applications,
                                                     personnes, comptes à privilège)
      app-criticality.json        criticité des applications (facultatif)
      nhi\NHI_Review.csv     revue des identités non humaines (facultatif)

    Sources facultatives des dépôts voisins (ignorées si absentes) :
      LDAP-App-Role-Audit   Role_Family_Mapping.csv (familles), Naming_Convention_Report.csv (nommage)
      IAM-JIT-PAM           Privileged_Account_Review.csv (comptes à privilèges)
                            bastion-lab\Bastion_Session_Audit.csv (sessions du bastion)
      IAM-JML-Lifecycle     sample-data\Leaver_Evidence.csv (délai de désactivation des départs)
      Okta-SSO-Debug-Lab    mfa-par-criticite\sample-data\Okta_Mfa_Compliance.csv (MFA exigé par criticité)
                            (criticité des outils d'administration des accès : app-criticality.json, AdminTools)

    Produit docs\data\risk-metrics.js (chargé par la page) et docs\data\risk-metrics.json (même
    contenu, pour d'autres consommateurs), et met à jour docs\data\history.json : une entrée par
    -SnapshotLabel, ce qui permet de comparer des périmètres ou des dates. Relancer avec le même
    libellé remplace l'entrée ; un nouveau libellé en ajoute une.

.PARAMETER SourcePath
    Dossier d'IAM-Access-Recertification. ..\IAM-Access-Recertification par défaut.

.PARAMETER SnapshotLabel
    Libellé de l'instantané enregistré dans l'historique (« Lab enrichi » par défaut).

.PARAMETER SnapshotDate
    Date de l'instantané (aujourd'hui par défaut). C'est aussi la date de référence des échéances :
    une violation SoD validée ou une révocation dont l'échéance est antérieure est « hors délai ».

.PARAMETER OutputFolder
    Dossier de données du site. docs\data par défaut.

.PARAMETER RoleAuditPath
    Dossier de LDAP-App-Role-Audit (..\..\LDAP-App-Role-Audit par défaut).

.PARAMETER PamPath
    Dossier d'IAM-JIT-PAM (..\..\IAM-JIT-PAM par défaut).

.PARAMETER JmlPath
    Dossier d'IAM-JML-Lifecycle (..\..\IAM-JML-Lifecycle par défaut).

.PARAMETER OktaPath
    Dossier d'Okta-SSO-Debug-Lab (..\..\Okta-SSO-Debug-Lab par défaut).

.EXAMPLE
    .\scripts\Get-RiskMetrics.ps1
#>

[CmdletBinding()]
param(
    [string]$SourcePath,
    [string]$CampaignFolder,
    [string]$SnapshotLabel = "Lab enrichi",
    [string]$SnapshotDate = (Get-Date -Format "yyyy-MM-dd"),
    [string]$OutputFolder,
    [string]$RoleAuditPath,
    [string]$PamPath,
    [string]$JmlPath,
    [string]$OktaPath
)

# Valeurs par défaut calculées ici : sous Windows PowerShell 5.1, $PSScriptRoot est vide dans le
# bloc param.
if (-not $SourcePath)   { $SourcePath   = Join-Path $PSScriptRoot "..\..\IAM-Access-Recertification" }
if (-not $OutputFolder) { $OutputFolder = Join-Path $PSScriptRoot "..\docs\data" }
$SourcePath = (Resolve-Path $SourcePath).Path
# Campagne mesurée : le dossier campagne-N le plus récent (SoD, décisions, révocations, qualité de revue de cette campagne) ;
# à défaut, les fichiers à la racine du dépôt.
if (-not $CampaignFolder) {
    $latestCampaign = @(Get-ChildItem $SourcePath -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^campagne-\d+$' -and (Test-Path (Join-Path $_.FullName "CertificationCampaign.csv")) } |
        Sort-Object { [int]($_.Name -replace '\D', '') }) | Select-Object -Last 1
    if ($latestCampaign) { $CampaignFolder = $latestCampaign.FullName }
}
if ($CampaignFolder) { $CampaignFolder = (Resolve-Path $CampaignFolder).Path }
# Sources complémentaires, facultatives (dépôts voisins) : calculées ici, $PSScriptRoot pouvant
# être vide dans le bloc param sous Windows PowerShell 5.1.
if (-not $RoleAuditPath) { $RoleAuditPath = Join-Path $PSScriptRoot "..\..\LDAP-App-Role-Audit" }
if (-not $PamPath)       { $PamPath       = Join-Path $PSScriptRoot "..\..\IAM-JIT-PAM" }
if (-not $JmlPath)       { $JmlPath       = Join-Path $PSScriptRoot "..\..\IAM-JML-Lifecycle" }
if (-not $OktaPath)      { $OktaPath      = Join-Path $PSScriptRoot "..\..\Okta-SSO-Debug-Lab" }
function Read-Optional { param([string]$Path) if (Test-Path $Path) { @(Import-Csv $Path) } else { Write-Host "Source facultative absente : $Path" -ForegroundColor Yellow; $null } }
$files = @{
    Sod        = "SoD_Violations.csv"
    Alibi      = "Alibi_Roles_Candidates.csv"
    Dormant    = "Dormant_Accounts.csv"
    Campaign   = "CertificationCampaign.csv"
    Remediation = "Remediation_Actions.csv"
    Audit      = "sample-data\LDAP_Applications_Roles_Audit.csv"
}
if ($CampaignFolder) {
    # Fichiers de la campagne : à la racine du dossier (SoD, décisions) et dans cloture\ (révocations, qualité, non traitées).
    foreach ($k in 'Sod', 'Campaign') { $f = Join-Path $CampaignFolder $files[$k]; if (Test-Path $f) { $files[$k] = $f.Substring($SourcePath.Length + 1) } }
    $cl = Join-Path $CampaignFolder "cloture\Remediation_Actions.csv"; if (Test-Path $cl) { $files["Remediation"] = $cl.Substring($SourcePath.Length + 1) }
}
foreach ($k in $files.Keys) {
    $path = Join-Path $SourcePath $files[$k]
    if (-not (Test-Path $path)) {
        Write-Host "Fichier introuvable : $path" -ForegroundColor Red
        exit 1
    }
}

function Read-Source { param([string]$Key) @(Import-Csv (Join-Path $SourcePath $files[$Key])) }

function ConvertTo-CountOrder {
    # Groupes (Group-Object) par effectif décroissant, puis par nom. L'ordre doit être le même partout :
    # Group-Object renvoie ses groupes triés par nom sous PowerShell 7 mais dans l'ordre d'apparition
    # sous Windows PowerShell 5.1, Sort-Object n'y garantit pas l'ordre des égalités, et les deux
    # versions ne comparent pas les chaînes de la même façon. Le nom est donc comparé octet par octet
    # (ordinal), une fois les accents retirés et en majuscules.
    param([object[]]$Groups)
    $keyOf = @{}
    foreach ($g in $Groups) {
        $d = $g.Name.Normalize([Text.NormalizationForm]::FormD)
        $keyOf[$g.Name] = (-join ($d.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })).ToUpperInvariant()
    }
    [string[]]$keys = @($keyOf.Values | Select-Object -Unique)
    [Array]::Sort($keys, [StringComparer]::Ordinal)
    $rank = @{}
    for ($i = 0; $i -lt $keys.Count; $i++) { $rank[$keys[$i]] = $i }
    @($Groups | Sort-Object @{ Expression = { $_.Count }; Descending = $true }, @{ Expression = { $rank[$keyOf[$_.Name]] } })
}

$sod = Read-Source Sod
# Cumuls SoD encore présents au dernier relevé : la liste suivie (SoD_Violations.csv) garde toutes les violations relevées, y compris celles
# que les révocations ont levées ; l'indicateur compte ce qui reste, rejoué sur l'audit du dernier relevé (dates de première détection conservées).
$sodRoot = @(Import-Csv (Join-Path $SourcePath "SoD_Violations.csv"))
$sodTracked = $sodRoot.Count
$sodRelDir = $null
if (Test-Path (Join-Path $SourcePath "releves")) {
    $lastRel = @(Get-ChildItem (Join-Path $SourcePath "releves") -Directory | Where-Object { $_.Name -match '^\d{4}-\d{2}-\d{2}(-\d+)?$' -and (Test-Path (Join-Path $_.FullName "Audit_Direct.csv")) } | Sort-Object Name) | Select-Object -Last 1
    if ($lastRel) { $sodRelDir = $lastRel.FullName }
}
$sodFinder = Join-Path $SourcePath "Find-SoDViolations.ps1"
if ($sodRelDir -and (Test-Path $sodFinder) -and (Test-Path (Join-Path $SourcePath "sod-rules.json"))) {
    $sodTmp = Join-Path ([IO.Path]::GetTempPath()) ("sod-open-" + [guid]::NewGuid().ToString("N") + ".csv")
    $sodArgs = @{ AuditCsv = (Join-Path $sodRelDir "Audit_Direct.csv"); SoDRulesJson = (Join-Path $SourcePath "sod-rules.json"); OutputCsv = $sodTmp; AsOf = $SnapshotDate }
    foreach ($pair in @(@('ExceptionsJson', 'sod-exceptions.json'), @('AppCriticalityJson', 'app-criticality.json'))) { $f = Join-Path $SourcePath $pair[1]; if (Test-Path $f) { $sodArgs[$pair[0]] = $f } }
    & $sodFinder @sodArgs 6> $null | Out-Null
    if (Test-Path $sodTmp) {
        $known = @{}; foreach ($r in $sodRoot) { $known["$($r.Person)|$($r.RuleName)"] = $r }
        $sod = @(Import-Csv $sodTmp | ForEach-Object {
            $k = $known["$($_.Person)|$($_.RuleName)"]
            if ($k) { $_.DetectedOn = $k.DetectedOn; $_.DueDate = $k.DueDate; $_.LastSeen = $SnapshotDate }
            $_ })
        # Décisions prises après la campagne (releves\sod-decisions.json) : règle validée et dérogation datée, comme dans AccessRisk
        # (même règle : une règle Critique n'est pas dérogeable ; la dérogation est évaluée à la date de l'instantané).
        $decisionsFile = Join-Path $SourcePath 'releves\sod-decisions.json'
        if (Test-Path -LiteralPath $decisionsFile) {
            foreach ($d in @(Get-Content -LiteralPath $decisionsFile -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })) {
                if (('{0:yyyy-MM-dd}' -f [datetime]$d.DecidedOn) -gt $SnapshotDate) { continue }
                foreach ($row in @($sod | Where-Object { $_.Person -eq $d.Person -and $_.RuleName -eq $d.RuleName })) {
                    $end = '{0:yyyy-MM-dd}' -f [datetime]$d.EndDate
                    $row.Status = 'Validée'
                    if ($row.Level -ne 'Critique') {
                        $running = $SnapshotDate -le $end
                        $row.Exception = if ($running) { "Active jusqu'au $end" } else { "Expirée le $end" }
                        $row.DueDate = if ($running) { '' } else { $end }
                    }
                }
            }
        }
        Remove-Item $sodTmp -Force -ErrorAction SilentlyContinue
    }
}
$alibi = Read-Source Alibi
$dormant = Read-Source Dormant
$campaign = Read-Source Campaign
$remediation = Read-Source Remediation
$audit = Read-Source Audit

# --- Périmètre (audit des rôles) ---
$applications = @($audit | Select-Object -ExpandProperty Application -Unique)
$roleRows = @($audit | Where-Object { $_.Role })
$people = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$privPeople = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($row in $roleRows) {
    foreach ($m in ($row.Members -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        [void]$people.Add($m)
        if ($row.Role -match '(?i)admin') { [void]$privPeople.Add($m) }
    }
}

# --- SoD ---
$sodByRule = @(ConvertTo-CountOrder ($sod | Group-Object RuleName) | ForEach-Object { [PSCustomObject]@{ rule = $_.Name; count = $_.Count } })

# Qualification des violations (colonnes Level, Status, AppCriticality, Exception, DueDate de
# Find-SoDViolations.ps1). Absentes d'un ancien fichier : les indicateurs valent alors 0.
$asOf = [datetime]$SnapshotDate
function Get-Count { param($Items, [scriptblock]$Filter) @($Items | Where-Object $Filter).Count }
$sodValidated = @($sod | Where-Object { -not $_.Status -or $_.Status -eq 'Validée' })
$sodPending   = $sod.Count - $sodValidated.Count
$sodOverdue   = Get-Count $sodValidated { $_.DueDate -and ([datetime]$_.DueDate) -lt $asOf }
$sodByLevel = foreach ($lvl in 'Critique', 'Élevé', 'Modéré') {
    [PSCustomObject]@{ level = $lvl; count = (Get-Count $sod { $_.Level -eq $lvl }) }
}
$sodByCriticality = foreach ($c in 'Très élevé', 'Élevé', 'Non sensible') {
    [PSCustomObject]@{ criticality = $c; count = (Get-Count $sod { $_.AppCriticality -eq $c }) }
}
$exceptions = [ordered]@{
    active  = Get-Count $sod { $_.Exception -like 'Active*' }
    expired = Get-Count $sod { $_.Exception -like 'Expirée*' }
    refused = Get-Count $sod { $_.Exception -like 'Non recevable*' }
}

# --- Remédiation : échéances (colonne DueDate de Complete-CertificationCampaign.ps1) ---
$remByDue = @($remediation | Where-Object DueDate | Group-Object DueDate | Sort-Object Name |
    ForEach-Object { [PSCustomObject]@{ dueDate = $_.Name; count = $_.Count } })
$remOverdue = Get-Count $remediation { $_.DueDate -and ([datetime]$_.DueDate) -lt $asOf }
# Vérification dans l'annuaire (Test-RemediationApplied.ps1) : une révocation décidée n'est pas faite.
# Le dernier relevé daté (releves\AAAA-MM-JJ, ou -2 le même jour) fait foi ; sinon la vérification de la campagne.
$verifFile = Join-Path $SourcePath "Remediation_Verification.csv"
$releves = Join-Path $SourcePath "releves"
if (Test-Path $releves) {
    $last = @(Get-ChildItem $releves -Directory | Where-Object Name -match '^\d{4}-\d{2}-\d{2}(-\d+)?$' | ForEach-Object Name | Sort-Object) | Select-Object -Last 1
    if ($last) { $verifFile = Join-Path (Join-Path $releves $last) "Remediation_Verification.csv" }
}
$verifRows = Read-Optional $verifFile
$verification = $null
if ($verifRows) {
    $verification = [ordered]@{
        verifiedOn = ($verifRows | Select-Object -First 1).VerifiedOn
        byStatus   = @(foreach ($s in 'Vérifiée', 'Vérifiée, non tracée', 'En attente', 'Hors délai', 'Échec') {
                        $c = @($verifRows | Where-Object Status -eq $s).Count
                        if ($c) { [PSCustomObject]@{ status = $s; count = $c } } })
        verified   = @($verifRows | Where-Object { $_.Status -like 'Vérifiée*' }).Count
        failed     = @($verifRows | Where-Object Status -eq 'Échec').Count
        items      = @($verifRows | Where-Object Status -ne 'En attente' | ForEach-Object {
                        [PSCustomObject]@{ person = $_.Person; role = $_.Role; ticket = $_.Ticket; path = $_.AccessPath; status = $_.Status; detail = $_.Detail } })
    }
}

# --- Modèle de rôles : criticité des applications, familles, nommage (sources facultatives) ---
$critPath = Join-Path $SourcePath "app-criticality.json"
$criticality = @()
if (Test-Path $critPath) {
    $apps = (Get-Content $critPath -Raw -Encoding UTF8 | ConvertFrom-Json).Applications
    $criticality = @(foreach ($c in 'Très élevé', 'Élevé', 'Non sensible') {
        $g = @($apps | Where-Object Criticality -eq $c)
        [PSCustomObject]@{ level = $c; count = $g.Count; applications = (($g.Application | Sort-Object) -join ', ') }
    })
}
# Outils d'administration des accès (midPoint, bastion, coffre, Okta, Wazuh) : déclarés dans la CMDB à part
# du catalogue métier, classés par Update-AppCriticality.ps1 (AdminTools de app-criticality.json).
$iamTools = @()
if (Test-Path $critPath) {
    $iamTools = @(@((Get-Content $critPath -Raw -Encoding UTF8 | ConvertFrom-Json).AdminTools) | Where-Object { $_ } | ForEach-Object {
        [PSCustomObject]@{ application = $_.Application; criticality = $_.Criticality; reason = "$($_.Note) ; $($_.Criteria)" } })
}
# Propriétaires des applications (app-owners.json, régénéré depuis la CMDB par Sync-FromCmdb.ps1)
$ownersPath = Join-Path $SourcePath "app-owners.json"
$owners = $null
if (Test-Path $ownersPath) {
    $ownerApps = @((Get-Content $ownersPath -Raw -Encoding UTF8 | ConvertFrom-Json).Applications)
    $known = @($applications)
    $owners = [ordered]@{
        applications = $known.Count
        withOwner    = @($known | Where-Object { $a = $_; $ownerApps | Where-Object { $_.Application -eq $a -and $_.Owner } }).Count
        withBackup   = @($known | Where-Object { $a = $_; $ownerApps | Where-Object { $_.Application -eq $a -and $_.Backup } }).Count
        fromCmdb     = [bool](Get-Content $ownersPath -Raw -Encoding UTF8).Contains('Sync-FromCmdb.ps1')
    }
    # Outils d'administration des accès : propriétaire et suppléant tenus dans la même CMDB.
    $toolsPath = Join-Path $SourcePath "admin-tools.json"
    if (Test-Path $toolsPath) {
        $toolDefs = @((Get-Content $toolsPath -Raw -Encoding UTF8 | ConvertFrom-Json).Tools)
        $owners.tools           = $toolDefs.Count
        $owners.toolsWithOwner  = @($toolDefs | Where-Object Owner).Count
        $owners.toolsWithBackup = @($toolDefs | Where-Object Backup).Count
    }
}
$familyRows = Read-Optional (Join-Path $RoleAuditPath "Role_Family_Mapping.csv")
$families = @(ConvertTo-CountOrder ($familyRows | Group-Object Family) |
    ForEach-Object { [PSCustomObject]@{ family = $_.Name; privilegeLevel = $_.Group[0].PrivilegeLevel; count = $_.Count } })
$namingRows = Read-Optional (Join-Path $RoleAuditPath "Naming_Convention_Report.csv")
$naming = $null
if ($namingRows) {
    $ok = @($namingRows | Where-Object Compliant -eq 'Oui').Count
    $naming = [ordered]@{
        total     = $namingRows.Count
        compliant = $ok
        rate      = [math]::Round(100 * $ok / $namingRows.Count, 1)
        issues    = @($namingRows | Where-Object Compliant -eq 'Non' | ForEach-Object {
            [PSCustomObject]@{ application = $_.Application; role = $_.Role; issues = $_.Issues; suggestion = $_.SuggestedName } })
    }
}

# --- Comptes à privilèges (source facultative : IAM-JIT-PAM) ---
$pamRows = Read-Optional (Join-Path $PamPath "Privileged_Account_Review.csv")
$privileged = $null
if ($pamRows) {
    $withRoles = @($pamRows | Where-Object PrivilegedRoles)
    $privileged = [ordered]@{
        examined     = $pamRows.Count
        compliant    = @($pamRows | Where-Object Compliant -eq 'Oui').Count
        withRoles    = $withRoles.Count
        nominative   = @($pamRows | Where-Object { $_.Findings -like 'Compte nominatif*' }).Count
        dedicated    = @($withRoles | Where-Object AccountType -eq 'Admin').Count
        byFinding    = @(ConvertTo-CountOrder ($pamRows | Where-Object Compliant -eq 'Non' | Group-Object { ($_.Findings -split ' ; ')[0] -replace ' :.*', '' }) |
                        ForEach-Object { [PSCustomObject]@{ finding = $_.Name; count = $_.Count } })
        items        = @($pamRows | Where-Object Compliant -eq 'Non' | ForEach-Object {
                        [PSCustomObject]@{ account = $_.SamAccountName; type = $_.AccountType; roles = $_.PrivilegedRoles; findings = $_.Findings } })
    }
}

# --- Bastion : sessions à privilèges (source facultative : IAM-JIT-PAM\bastion-lab) ---
$bastionRows = Read-Optional (Join-Path $PamPath "bastion-lab\Bastion_Session_Audit.csv")
$bastion = $null
if ($bastionRows) {
    $sessions = @($bastionRows | Where-Object Source -eq 'Bastion')
    $bastion = [ordered]@{
        sessions   = $sessions.Count
        compliant  = @($sessions | Where-Object Status -eq 'Conforme').Count
        recorded   = @($sessions | Where-Object Recording -eq 'Oui').Count
        breakGlass = @($sessions | Where-Object Status -eq 'Accès de secours').Count
        directRdp  = @($bastionRows | Where-Object Status -eq 'RDP hors bastion').Count
        dcLogons   = @($bastionRows | Where-Object Source -ne 'Bastion').Count
    }
}
# --- Identités non humaines (source facultative : IAM-Access-Recertification\nhi) ---
$nhiRows = Read-Optional (Join-Path $SourcePath "nhi\NHI_Review.csv")
$nhi = $null
if ($nhiRows) {
    $nhi = [ordered]@{
        total     = $nhiRows.Count
        compliant = @($nhiRows | Where-Object Risk -eq 'Conforme').Count
        high      = @($nhiRows | Where-Object Risk -eq 'Élevé').Count
        medium    = @($nhiRows | Where-Object Risk -eq 'Moyen').Count
        disabled  = @($nhiRows | Where-Object Risk -eq 'Désactivé').Count
        byKind    = @(ConvertTo-CountOrder ($nhiRows | Group-Object Kind) | ForEach-Object {
                        [PSCustomObject]@{ kind = $_.Name; count = $_.Count; compliant = @($_.Group | Where-Object Risk -eq 'Conforme').Count } })
        items     = @($nhiRows | Where-Object Risk -in 'Élevé', 'Moyen' | ForEach-Object {
                        [PSCustomObject]@{ identity = $_.Identity; kind = $_.Kind; risk = $_.Risk; findings = $_.Findings; reviewer = $_.Reviewer } })
    }
}
# --- Départs : délai de désactivation contre la cible (source facultative : IAM-JML-Lifecycle) ---
$leaverRows = Read-Optional (Join-Path $JmlPath "sample-data\Leaver_Evidence.csv")
$leavers = $null
if ($leaverRows) {
    # Le délai peut être écrit « 2,8 » (culture française) ou « 2.8 » : lu dans les deux formats.
    $items = @($leaverRows | ForEach-Object {
        $d = if ($_.DelayHours) { [double]::Parse(($_.DelayHours -replace ',', '.'), [Globalization.CultureInfo]::InvariantCulture) } else { $null }
        [PSCustomObject]@{ account = $_.SamAccountName; reason = $_.Reason; eventDate = $_.EventDate; disabledAt = $_.DisabledAt; delayHours = $d; slaRespected = $_.SlaRespected }
    })
    $measured = @($items | Where-Object { $null -ne $_.delayHours })
    $within = @($measured | Where-Object slaRespected -eq 'Oui').Count
    $leavers = [ordered]@{
        count     = $items.Count
        measured  = $measured.Count
        withinSla = $within
        slaHours  = 24
        rate      = if ($measured.Count) { [math]::Round(100 * $within / $measured.Count, 1) } else { $null }
        avgDelay  = if ($measured.Count) { [math]::Round(($measured.delayHours | Measure-Object -Average).Average, 1) } else { $null }
        maxDelay  = if ($measured.Count) { ($measured.delayHours | Measure-Object -Maximum).Maximum } else { $null }
        items     = $items
    }
}

# --- MFA exigé selon la criticité (source facultative : Okta-SSO-Debug-Lab) ---
$mfaRows = Read-Optional (Join-Path $OktaPath "mfa-par-criticite\sample-data\Okta_Mfa_Compliance.csv")
$mfa = $null
if ($mfaRows) {
    $ok = @($mfaRows | Where-Object Status -eq 'Conforme').Count
    $mfa = [ordered]@{
        checked   = $mfaRows.Count
        compliant = $ok
        rate      = [math]::Round(100 * $ok / $mfaRows.Count, 1)
        items     = @($mfaRows | ForEach-Object { [PSCustomObject]@{
                        application = $_.Application; criticality = $_.Criticality; required = $_.RequiredFactors
                        policy = $_.Policy; effective = $_.EffectiveFactors; status = $_.Status; weakRules = $_.WeakRules } })
    }
}

# --- Campagne par criticité (colonnes AppCriticality, ReviewFrequency de New-CertificationCampaign.ps1) ---
$campaignByCriticality = @($campaign | Where-Object AppCriticality | Group-Object AppCriticality |
    ForEach-Object { [PSCustomObject]@{ criticality = $_.Name; count = $_.Count; frequency = $_.Group[0].ReviewFrequency } } |
    Sort-Object @{ Expression = { @{ 'Très élevé' = 0; 'Élevé' = 1; 'Non sensible' = 2 }[$_.criticality] } })

# --- Rôles alibi et comptes à risque au dernier relevé ---
# Alibi_Roles_Candidates.csv et Dormant_Accounts.csv sont les constats d'origine (jeu d'exemple). Dès qu'un relevé daté
# existe, les rôles alibi sont recherchés dans son audit (Find-AlibiRoles.ps1, membres effectifs) et chaque compte signalé
# est suivi : traité quand le relevé le trouve désactivé et sans plus aucun accès (même règle que le risque résiduel d'AccessRisk).
$relAudit = if ($sodRelDir) { Join-Path $sodRelDir "Audit_ResolveNested.csv" } else { $null }
if ($relAudit -and -not (Test-Path $relAudit)) { $relAudit = $null }
$releveDate = if ($relAudit) { (Split-Path $sodRelDir -Leaf).Substring(0, 10) } else { $null }
$originCount = @{}
foreach ($row in $roleRows) { $originCount["$($row.Application):$($row.Role)"] = [int]$row.MemberCount }
$alibiFinder = Join-Path $SourcePath "Find-AlibiRoles.ps1"
if ($relAudit -and (Test-Path $alibiFinder)) {
    $alibiTmp = Join-Path ([IO.Path]::GetTempPath()) ("alibi-" + [guid]::NewGuid().ToString("N") + ".csv")
    & $alibiFinder -AuditCsv $relAudit -OutputCsv $alibiTmp 6> $null | Out-Null
    $alibi = if (Test-Path $alibiTmp) { @(Import-Csv $alibiTmp) } else { @() }
    Remove-Item $alibiTmp -Force -ErrorAction SilentlyContinue
}
# Accès retirés par une révocation constatée dans l'annuaire (Application:Rôle, et Personne|Application:Rôle).
$revokedRoles = @{}
$revokedAccess = @{}
foreach ($v in @($verifRows | Where-Object { $_ -and $_.Status -like 'Vérifiée*' })) {
    $revokedRoles["$($v.Application):$($v.Role)"] = $true
    $revokedAccess["$($v.Person -replace '\s*\(.*\)$', '')|$($v.Application):$($v.Role)"] = $true
}
$alibiItems = @($alibi | ForEach-Object {
    $key = "$($_.Application):$($_.Role)"
    $origin = if ($originCount.ContainsKey($key)) { $originCount[$key] } else { $null }
    [PSCustomObject]@{
        application   = $_.Application; role = $_.Role; members = [int]$_.MemberCount; originMembers = $origin
        signal        = ($_.Signal -replace ' — ', ' : ' -replace '\b1 membre\(s\)', '1 membre' -replace 'membre\(s\)', 'membres')
        byRevocation  = [bool]($revokedRoles[$key] -and $null -ne $origin -and $origin -gt [int]$_.MemberCount)
    } })
$alibiEmpty = @($alibi | Where-Object { $_.Signal -match '^Vide' }).Count
$alibiNear = $alibi.Count - $alibiEmpty

# --- Comptes à risque ---
$disabledAtReleve = @{}
$accessAtReleve = @{}
$relInventory = if ($relAudit) { Join-Path $sodRelDir "Accounts_Inventory.csv" } else { $null }
$accountsTracked = [bool]($relInventory -and (Test-Path $relInventory))
if ($accountsTracked) {
    foreach ($r in @(Import-Csv $relInventory)) { if ($r.Enabled -eq 'False') { $disabledAtReleve[$r.SamAccountName] = $true } }
    foreach ($r in @(Import-Csv $relAudit | Where-Object Role)) {
        foreach ($m in ($r.Members -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) { $accessAtReleve[$m] = $true }
    }
}
foreach ($d in $dormant) {
    $treated = $accountsTracked -and $disabledAtReleve[$d.SamAccountName] -and -not $accessAtReleve[$d.Name]
    $d | Add-Member -NotePropertyName Treated -NotePropertyValue ([bool]$treated) -Force
}
$openRisk = @($dormant | Where-Object { -not $_.Treated })
$dormantBySignal = @(ConvertTo-CountOrder ($dormant | Group-Object Signal) | ForEach-Object {
    $open = @($_.Group | Where-Object { -not $_.Treated }).Count
    [PSCustomObject]@{ signal = $_.Name; count = $open; treated = $_.Count - $open } })
$dormantBySeverity = @($openRisk | Group-Object Severity |
    Sort-Object @{ Expression = { @{ 'Élevée' = 0; 'Moyenne' = 1; 'Faible' = 2 }[$_.Name] } } |
    ForEach-Object { [PSCustomObject]@{ severity = $_.Name; count = $_.Count } })
$riskAccounts = @($openRisk | Select-Object -ExpandProperty SamAccountName -Unique).Count
$riskAccountsFound = @($dormant | Select-Object -ExpandProperty SamAccountName -Unique).Count

# --- Périmètre au dernier relevé : personnes qui ont encore au moins un accès ---
$scopeAtReleve = $null
if ($relAudit) {
    $relPeople = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $relPriv = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($row in @(Import-Csv $relAudit | Where-Object Role)) {
        foreach ($m in ($row.Members -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
            [void]$relPeople.Add($m)
            if ($row.Role -match '(?i)admin') { [void]$relPriv.Add($m) }
        }
    }
    $scopeAtReleve = [ordered]@{ date = $releveDate; people = $relPeople.Count; privilegedPeople = $relPriv.Count }
}
# Rôles du modèle (rapport de nommage) absents de l'audit : application préparée avant sa mise en production.
if ($naming) {
    $auditKeys = @{}
    foreach ($row in $roleRows) { $auditKeys["$($row.Application):$($row.Role)"] = $true }
    $naming.notAudited = @(ConvertTo-CountOrder (@($namingRows | Where-Object { -not $auditKeys["$($_.Application):$($_.Role)"] }) | Group-Object Application) |
        ForEach-Object { [PSCustomObject]@{ application = $_.Name; roles = $_.Count } })
}

# --- Campagne ---
$approve = @($campaign | Where-Object { $_.Decision.Trim().ToLower() -eq 'approve' }).Count
$revoke = @($campaign | Where-Object { $_.Decision.Trim().ToLower() -eq 'revoke' }).Count
$untreated = $campaign.Count - $approve - $revoke
# Revue : priorités, reviewers, qualité, règle de clôture (colonnes et fichiers facultatifs)
$byPriority = @(foreach ($p in 'Haute', 'Moyenne', 'Basse') {
    $g = @($campaign | Where-Object Priority -eq $p)
    if ($g.Count) { [PSCustomObject]@{ priority = $p; count = $g.Count; decided = @($g | Where-Object { $_.Decision.Trim() }).Count } }
})
$qualityPath = Join-Path $SourcePath "Review_Quality.csv"; $untreatedPath = Join-Path $SourcePath "Untreated_Actions.csv"
if ($CampaignFolder) { foreach ($n in 'Review_Quality.csv', 'Untreated_Actions.csv') { $f = Join-Path $CampaignFolder "cloture\$n"; if (Test-Path $f) { if ($n -eq 'Review_Quality.csv') { $qualityPath = $f } else { $untreatedPath = $f } } } }
$qualityRows = Read-Optional $qualityPath
$microRows = @(Get-ChildItem (Join-Path $SourcePath "micro-certifications") -Filter *.csv -ErrorAction SilentlyContinue | ForEach-Object { Import-Csv $_.FullName })
$microLines = if ($microRows.Count) { $microRows.Count } else { $null }
$microPending = if ($microRows.Count) { @($microRows | Where-Object { -not "$($_.Decision)".Trim() }).Count } else { $null }
# Accès d'un mover retiré depuis par une révocation constatée : la micro-certification n'a plus d'objet.
$microRevoked = if ($microRows.Count) { @($microRows | Where-Object { $revokedAccess["$($_.Person -replace '\s*\(.*\)$', '')|$($_.Application):$($_.Role)"] }).Count } else { $null }
$microDue = if ($microRows.Count) { @($microRows | Where-Object DueDate | ForEach-Object DueDate | Sort-Object) | Select-Object -First 1 } else { $null }
$untreatedRows = Read-Optional $untreatedPath
$review = [ordered]@{
    reviewers         = @($campaign | Where-Object Reviewer | Select-Object -ExpandProperty Reviewer -Unique).Count
    selfReviewAvoided = @($campaign | Where-Object { $_.ReviewerRole -like '*auto-revue*' }).Count
    byPriority        = $byPriority
    qualityFindings   = if (Test-Path $qualityPath) { @($qualityRows | Where-Object { $_ }).Count } else { $null }   # fichier vide = 0 constat
    qualityByType     = @(ConvertTo-CountOrder ($qualityRows | Where-Object { $_ } | Group-Object Finding) | ForEach-Object { [PSCustomObject]@{ finding = $_.Name; count = $_.Count } })
    defaultRevocations = if ($untreatedRows) { @($untreatedRows | Where-Object Action -eq 'Révocation par défaut').Count } else { $null }
    escalations        = if ($untreatedRows) { @($untreatedRows | Where-Object Action -eq 'Escalade').Count } else { $null }
    # Revue au fil de l'eau (New-MoverMicroCertification.ps1) : micro-campagnes déclenchées par un mover.
    microCertPending   = $microPending
    microCertLines     = $microLines
    microCertRevoked   = $microRevoked
    microCertDue       = $microDue
}
$campaignClosed = [bool]($CampaignFolder -and (Test-Path (Join-Path $CampaignFolder 'cloture')))
$decidedPct = if ($campaign.Count -gt 0) { [math]::Round(100 * ($approve + $revoke) / $campaign.Count, 1) } else { 0 }

$metrics = [ordered]@{
    generatedAt = (Get-Date -Format "yyyy-MM-dd HH:mm")
    scope       = [ordered]@{ applications = $applications.Count; roles = $roleRows.Count; people = $people.Count; privilegedPeople = $privPeople.Count; atReleve = $scopeAtReleve }
    asOf        = $SnapshotDate
    kpis        = [ordered]@{
        sodViolations = $sod.Count
        sodTracked    = $sodTracked
        sodPeople     = @($sod | Select-Object -ExpandProperty Person -Unique).Count
        sodCritical   = ($sodByLevel | Where-Object level -eq 'Critique').count
        sodOverdue    = $sodOverdue
        sodPending    = $sodPending
        exceptionsActive  = $exceptions.active
        exceptionsExpired = $exceptions.expired
        revocationsOverdue = $remOverdue
        namingRate         = if ($naming) { $naming.rate } else { $null }
        privilegedNominative = if ($privileged) { $privileged.nominative } else { $null }
        leaversSlaRate       = if ($leavers) { $leavers.rate } else { $null }
        mfaRate              = if ($mfa) { $mfa.rate } else { $null }
        alibiRoles    = $alibi.Count
        alibiEmpty    = $alibiEmpty
        alibiNearEmpty = $alibiNear
        alibiByRevocation = @($alibiItems | Where-Object byRevocation).Count
        riskAccounts  = $riskAccounts
        riskFindings  = $openRisk.Count
        riskAccountsFound = $riskAccountsFound
        riskFindingsFound = $dormant.Count
        revocations   = $remediation.Count
        campaignLines = $campaign.Count
        decidedPercent = $decidedPct
    }
    campaign    = [ordered]@{ approved = $approve; revoked = $revoke; untreated = $untreated; closed = $campaignClosed; byCriticality = $campaignByCriticality; review = $review }
    remediation = [ordered]@{ byDue = $remByDue; overdue = $remOverdue; verification = $verification }
    roleModel   = [ordered]@{ criticality = $criticality; iamTools = @($iamTools); families = $families; naming = $naming; owners = $owners }
    privileged  = $privileged
    leavers     = $leavers
    bastion     = $bastion
    nhi         = $nhi
    mfa         = $mfa
    sod         = [ordered]@{
        byRule        = $sodByRule
        byLevel       = @($sodByLevel)
        byCriticality = @($sodByCriticality)
        exceptions    = $exceptions
        violations    = @($sod | ForEach-Object { [PSCustomObject]@{
            person = $_.Person; rule = $_.RuleName; access1 = $_.Access1; access2 = $_.Access2
            level = $_.Level; status = $_.Status; criticality = $_.AppCriticality
            exception = $_.Exception; dueDate = $_.DueDate; overdue = [bool]($_.DueDate -and ([datetime]$_.DueDate) -lt $asOf -and (-not $_.Status -or $_.Status -eq 'Validée'))
        } })
    }
    alibi       = $alibiItems
    alibiAsOf   = $releveDate
    accounts    = [ordered]@{
        asOf       = $(if ($accountsTracked) { $releveDate } else { $null })
        bySignal   = $dormantBySignal
        bySeverity = $dormantBySeverity
        items      = @($dormant | ForEach-Object { [PSCustomObject]@{ account = $_.SamAccountName; name = $_.Name; signal = $_.Signal; severity = $_.Severity; roles = $_.Roles; treated = $_.Treated
            detail = ($_.Detail -replace '\b1 accès conservé\(s\)', '1 accès conservé' -replace 'conservé\(s\)', 'conservés') } })
    }
}

# --- Série des campagnes (IAM-Access-Recertification\mesures\Campaign_Metrics.csv) : un point par campagne, écrit à la clôture ---
$campaignSeries = @()
$seriesCsv = Join-Path $SourcePath 'mesures\Campaign_Metrics.csv'
if (Test-Path -LiteralPath $seriesCsv) {
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $campaignSeries = @(Import-Csv -LiteralPath $seriesCsv -Encoding UTF8 | ForEach-Object {
        [ordered]@{
            campaign = $_.Campaign; asOf = $_.AsOf; sealed = [bool]$_.SealManifestSha256
            lines = [int]$_.Lines; decided = [int]$_.Decided; treatmentRate = [double]::Parse($_.TreatmentRate, $inv)
            approved = [int]$_.Approved; revoked = [int]$_.Revoked; untreated = [int]$_.Untreated
            riskScoreTotal = [int]$_.RiskScoreTotal; sodViolations = [int]$_.SoDViolations; sodCritical = [int]$_.SoDCritical
            event = $_.Event
        }
    } | Sort-Object { $_.asOf })
}

# --- Historique : une entrée par libellé ---
New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
$historyPath = Join-Path $OutputFolder "history.json"
$history = @()
# ForEach-Object énumère le tableau : Windows PowerShell 5.1 le renvoie comme un seul objet.
if (Test-Path $historyPath) { $history = @(Get-Content $historyPath -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ }) }
$entry = [PSCustomObject]@{
    label         = $SnapshotLabel
    date          = $SnapshotDate
    source        = "calculé par Get-RiskMetrics.ps1"
    applications  = $applications.Count
    people        = $people.Count
    sodViolations = $sod.Count
    sodCritical   = ($sodByLevel | Where-Object level -eq 'Critique').count
    sodOverdue    = $sodOverdue
    namingRate    = if ($naming) { $naming.rate } else { $null }
    privilegedNominative = if ($privileged) { $privileged.nominative } else { $null }
    leaversSlaRate = if ($leavers) { $leavers.rate } else { $null }
    mfaRate        = if ($mfa) { $mfa.rate } else { $null }
    alibiRoles    = $alibi.Count
    campaignLines = $campaign.Count
    revocations   = $remediation.Count
    riskAccounts  = $riskAccounts
}
$history = @($history | Where-Object { $_.label -ne $SnapshotLabel }) + $entry
# Tri par date, puis dans l'ordre d'origine : le tri de Windows PowerShell 5.1 n'est pas stable.
$position = @{}; for ($i = 0; $i -lt $history.Count; $i++) { $position[$history[$i].label] = $i }
$history = @($history | Sort-Object date, @{ Expression = { $position[$_.label] } })
$metrics["history"] = $history
$metrics["campaignSeries"] = $campaignSeries

$utf8 = New-Object System.Text.UTF8Encoding($false)
$json = $metrics | ConvertTo-Json -Depth 8
[System.IO.File]::WriteAllText((Join-Path $OutputFolder "risk-metrics.json"), $json, $utf8)
[System.IO.File]::WriteAllText((Join-Path $OutputFolder "risk-metrics.js"), "window.RISK_METRICS = $json;`n", $utf8)
[System.IO.File]::WriteAllText($historyPath, ($history | ConvertTo-Json -Depth 4), $utf8)

Write-Host "=== Indicateurs calculés -> $OutputFolder ===" -ForegroundColor Green
Write-Host ("  périmètre : {0} applications, {1} rôles, {2} personnes ({3} avec un rôle Admin)" -f $applications.Count, $roleRows.Count, $people.Count, $privPeople.Count)
Write-Host ("  SoD : {0} ; alibi : {1} ; comptes à risque : {2} ; campagne : {3} lignes ({4} approuvées, {5} révoquées, {6} non traitées)" -f $sod.Count, $alibi.Count, $riskAccounts, $campaign.Count, $approve, $revoke, $untreated)
if ($naming) { Write-Host ("  nommage : {0} / {1} rôles conformes ({2} %)" -f $naming.compliant, $naming.total, $naming.rate) }
if ($privileged) { Write-Host ("  privilèges : {0} comptes avec un rôle Admin, dont {1} nominatifs ; {2} / {3} comptes conformes" -f $privileged.withRoles, $privileged.nominative, $privileged.compliant, $privileged.examined) }
if ($leavers) { Write-Host ("  départs : {0} / {1} sous {2} h ; délai moyen {3} h, maximum {4} h" -f $leavers.withinSla, $leavers.measured, $leavers.slaHours, $leavers.avgDelay, $leavers.maxDelay) }
if ($owners) { Write-Host ("  propriétaires : {0} / {1} applications avec propriétaire, {2} avec suppléant ; {3} / {4} outils d'administration des accès" -f $owners.withOwner, $owners.applications, $owners.withBackup, $owners.toolsWithOwner, $owners.tools) }
if ($bastion) { Write-Host ("  bastion : {0} / {1} sessions conformes, {2} enregistrées ; RDP hors bastion : {3}" -f $bastion.compliant, $bastion.sessions, $bastion.recorded, $bastion.directRdp) }
if ($nhi) { Write-Host ("  identités non humaines : {0} / {1} conformes, {2} à risque élevé, {3} moyen, {4} désactivées" -f $nhi.compliant, $nhi.total, $nhi.high, $nhi.medium, $nhi.disabled) }
if ($mfa) { Write-Host ("  MFA : {0} / {1} applications Okta conformes à leur criticité ({2} %)" -f $mfa.compliant, $mfa.checked, $mfa.rate) }
if ($criticality) { Write-Host ("  criticité : " + (($criticality | ForEach-Object { "$($_.level) $($_.count)" }) -join ', ')) }
Write-Host ("  au {0} : SoD Critique {1}, hors délai {2}, à valider {3} ; dérogations actives {4}, expirées {5} ; révocations hors délai {6}" -f $SnapshotDate, ($sodByLevel | Where-Object level -eq 'Critique').count, $sodOverdue, $sodPending, $exceptions.active, $exceptions.expired, $remOverdue)
