#requires -Version 5.1
<#
.SYNOPSIS
    AccessRisk : évalue, explique et classe le risque de chaque identité.

.DESCRIPTION
    Rapproche d'abord les identités (Normalize-Identities.ps1), puis applique le modèle de CONCEPTION.md :
    chaque famille de facteurs compte une fois par personne, avec les points de la campagne de
    recertification. Deux scores :
      - inhérent : avant dérogations et remédiations ;
      - résiduel : une dérogation active ramène le cumul SoD à 1 point et les accès retirés (révocation
        vérifiée, ou absents du dernier relevé de l'annuaire) ne comptent plus.
    Une révocation décidée et hors délai ajoute 2 points : le risque est connu et n'est pas traité.
    Un compte orphelin qui détient un rôle d'administration est Critique d'office.
    Chaque niveau au-dessus de Faible a un délai de traitement et un décideur (README, pilotage par le risque). Le
    délai court à partir du relevé qui établit le niveau, lu dans le résultat précédent ; il est dépassé quand le
    relevé traité est postérieur à l'échéance. Une aggravation ne repousse jamais une échéance déjà fixée. L'échéance
    d'un constat encore ouvert (cumul SoD validé sans dérogation active, révocation décidée) l'emporte quand elle est
    plus courte, même pour un risque faible.
    Le score est un indicateur relatif d'aide à la décision, pas une probabilité de compromission.

.PARAMETER SourcePath
    Dossier d'IAM-Access-Recertification.

.PARAMETER PamPath
    Dossier d'IAM-JIT-PAM.

.PARAMETER OutputPath
    Jeu de données produit pour le dashboard.

.PARAMETER IdentitiesPath
    Fichier des identités rapprochées.

.PARAMETER RelevePath
    Relevé daté de l'annuaire (releves\AAAA-MM-JJ). Le plus récent d'IAM-Access-Recertification par défaut ;
    sans relevé, les accès de la campagne sont pris tels quels.

.PARAMETER AsOf
    Date du relevé des sources.
#>
[CmdletBinding()]
param(
    [string]$SourcePath,
    [string]$PamPath,
    [string]$OutputPath,
    [string]$IdentitiesPath,
    [string]$RelevePath,
    [string]$AsOf
)

$ErrorActionPreference = 'Stop'
if (-not $SourcePath)     { $SourcePath = Join-Path $PSScriptRoot '..\..\IAM-Access-Recertification' }
if (-not $PamPath)        { $PamPath = Join-Path $PSScriptRoot '..\..\IAM-JIT-PAM' }
if (-not $OutputPath)     { $OutputPath = Join-Path $PSScriptRoot '..\docs\accessrisk\identity-risk.json' }
if (-not $IdentitiesPath) { $IdentitiesPath = Join-Path $PSScriptRoot 'data\identities.json' }
if (-not $RelevePath) {
    $releves = Join-Path $SourcePath 'releves'
    if (Test-Path -LiteralPath $releves) {
        # Dossiers nommés AAAA-MM-JJ, puis AAAA-MM-JJ-2 pour un second relevé le même jour : le plus récent est
        # le dernier dans l'ordre alphabétique.
        $last = @(Get-ChildItem -LiteralPath $releves -Directory | Where-Object Name -match '^\d{4}-\d{2}-\d{2}(-\d+)?$' | ForEach-Object Name | Sort-Object) | Select-Object -Last 1
        if ($last) { $RelevePath = Join-Path $releves $last }
    }
}
if (-not $AsOf) { $AsOf = if ($RelevePath) { (Split-Path $RelevePath -Leaf) -replace '^(\d{4}-\d{2}-\d{2})-\d+$', '$1' } else { '2026-11-28' } }

& (Join-Path $PSScriptRoot 'Normalize-Identities.ps1') -SourcePath $SourcePath -PamPath $PamPath -OutputPath $IdentitiesPath -RelevePath $RelevePath -AsOf $AsOf 6> $null
$identities = @((Get-Content -LiteralPath $IdentitiesPath -Raw -Encoding UTF8 | ConvertFrom-Json).identities)

# --- Modèle : points et seuils (CONCEPTION.md, sections 2 et 5) ---
$criticalityPoints = @{ 'Très élevé' = 3; 'Élevé' = 2; 'Non sensible' = 1 }
$sodPoints         = @{ 'Critique' = 5; 'Élevé' = 4; 'Modéré' = 3 }
$accountPoints     = @{ 'Élevée' = 4; 'Moyenne' = 3; 'Faible' = 1 }
$thresholds        = [ordered]@{ CRITICAL = 12; HIGH = 9; MEDIUM = 6 }
$levelRank         = @{ CRITICAL = 4; HIGH = 3; MEDIUM = 2; LOW = 1 }

$delayDays          = @{ CRITICAL = 2; HIGH = 15; MEDIUM = 30 }   # 48 heures = 2 jours : les relevés sont datés au jour
$deciders           = @{ CRITICAL = 'RSSI'; HIGH = 'Propriétaire de l''application'; MEDIUM = 'Propriétaire de l''application'; LOW = 'Responsable hiérarchique' }

# Résultat précédent : il porte la date à laquelle chaque niveau a été établi.
$previous = @{}
if (Test-Path -LiteralPath $OutputPath) {
    $old = Get-Content -LiteralPath $OutputPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($item in @($old.identities)) {
        # PowerShell 7 relit une date ISO en DateTime : elle est remise au format AAAA-MM-JJ.
        $since = if ($item.levelSince) { $item.levelSince } else { $old.asOf }
        $previous[$item.identityId] = @{ level = $item.level; since = ('{0:yyyy-MM-dd}' -f [datetime]$since); due = $(if ($item.levelDueDate) { '{0:yyyy-MM-dd}' -f [datetime]$item.levelDueDate } else { '' }) }
    }
}

function Get-Delay([string]$Id, [string]$Level, [string[]]$FindingDates) {
    $since = $AsOf
    $due = ''
    $before = $previous[$Id]
    if ($before -and $before.since -gt $AsOf) { $before = $null }   # relevé plus ancien rejoué : rien à reprendre
    if ($before -and $before.level -eq $Level) { $since = $before.since }
    if ($delayDays.ContainsKey($Level)) {
        $culture = [Globalization.CultureInfo]::InvariantCulture
        $due = [datetime]::ParseExact($since, 'yyyy-MM-dd', $culture).AddDays($delayDays[$Level]).ToString('yyyy-MM-dd')
        # Niveau inchangé ou aggravé : l'échéance déjà fixée reste un plafond.
        if ($before -and $before.due -and $levelRank[$Level] -ge $levelRank[$before.level] -and $before.due -lt $due) { $due = $before.due }
    }
    # Les dates des constats ne sont pas mémorisées : elles disparaissent avec le constat.
    $shortest = @(Get-OrdinalSort @(@($due) + @($FindingDates) | Where-Object { $_ })) | Select-Object -First 1
    @{ since = $since; levelDue = $due; due = "$shortest"; overdue = [bool]($shortest -and $AsOf -gt $shortest) }
}

function Get-Level([int]$Score) {
    foreach ($level in $thresholds.Keys) { if ($Score -ge $thresholds[$level]) { return $level } }
    'LOW'
}

function Get-OrdinalSort([string[]]$Values) {
    $copy = @($Values)
    [Array]::Sort($copy, [StringComparer]::OrdinalIgnoreCase)
    $copy
}

# --- Rattachement des lignes des sources aux identités ---
$idOf = @{}
foreach ($identity in $identities) {
    foreach ($account in $identity.accounts) { $idOf[$account] = $identity.identityId }
}
foreach ($identity in $identities) {
    foreach ($alias in $identity.aliases) { $idOf[$alias] = $identity.identityId }
}

function Get-ByIdentity([string]$Path, [string]$Column) {
    # Lignes d'un CSV regroupées par identité ; les comptes non humains ne sont rattachés à personne.
    $byId = @{}
    if (-not (Test-Path -LiteralPath $Path)) { Write-Warning "Source absente, ignorée : $Path"; return $byId }
    foreach ($row in (Import-Csv -LiteralPath $Path -Encoding UTF8)) {
        $name = "$($row.$Column)".Trim()
        if (-not $name -or -not $idOf.ContainsKey($name)) { continue }
        $id = $idOf[$name]
        if (-not $byId.ContainsKey($id)) { $byId[$id] = New-Object System.Collections.ArrayList }
        [void]$byId[$id].Add($row)
    }
    $byId
}

$campaign  = Get-ByIdentity (Join-Path $SourcePath 'CertificationCampaign.csv') 'Person'
$sodRows   = Get-ByIdentity (Join-Path $SourcePath 'SoD_Violations.csv') 'Person'
$sodOpenKeys = [System.Collections.Generic.HashSet[string]]::new()   # cumuls encore présents au relevé (ni retirés, ni levés)
$untreated = Get-ByIdentity (Join-Path $SourcePath 'Untreated_Actions.csv') 'Person'
$verificationFolder = if ($RelevePath) { $RelevePath } else { $SourcePath }
$verified  = Get-ByIdentity (Join-Path $verificationFolder 'Remediation_Verification.csv') 'Person'

# Accès constatés dans le dernier relevé de l'annuaire : identité -> « Application:Rôle »
$membership = $null
$auditAccess = @{}
$appCriticality = @{}
if ($RelevePath) {
    $criticalityFile = Join-Path $SourcePath 'app-criticality.json'
    if (Test-Path -LiteralPath $criticalityFile) {
        foreach ($app in (Get-Content -LiteralPath $criticalityFile -Raw -Encoding UTF8 | ConvertFrom-Json).Applications) { $appCriticality[$app.Application] = $app.Criticality }
    }
    $membership = @{}
    foreach ($row in (Import-Csv -LiteralPath (Join-Path $RelevePath 'Audit_ResolveNested.csv') -Encoding UTF8)) {
        foreach ($member in @($row.Members -split ';')) {
            $name = "$member".Trim()
            if (-not $name -or -not $idOf.ContainsKey($name)) { continue }
            $id = $idOf[$name]
            $key = "$($row.Application):$($row.Role)"
            if (-not $membership.ContainsKey($id)) { $membership[$id] = @{} }
            $membership[$id][$key] = $true
            $auditAccess[$key] = $row
        }
    }
}
# Comptes désactivés constatés par le relevé (Accounts_Inventory.csv, facultatif).
$disabled = @{}
if ($RelevePath -and (Test-Path -LiteralPath (Join-Path $RelevePath 'Accounts_Inventory.csv'))) {
    foreach ($row in (Import-Csv -LiteralPath (Join-Path $RelevePath 'Accounts_Inventory.csv') -Encoding UTF8)) {
        if ($row.Enabled -eq 'False') { $disabled[$row.SamAccountName] = $true }
    }
}
$dormant   = Get-ByIdentity (Join-Path $SourcePath 'Dormant_Accounts.csv') 'SamAccountName'
$privReview = Get-ByIdentity (Join-Path $PamPath 'Privileged_Account_Review.csv') 'SamAccountName'

$mobility = @{}
$mobilityFolder = Join-Path $SourcePath 'micro-certifications'
if (Test-Path -LiteralPath $mobilityFolder) {
    foreach ($file in (Get-OrdinalSort @(Get-ChildItem -LiteralPath $mobilityFolder -Filter 'MoverMicroCertification*.csv' | ForEach-Object FullName))) {
        $part = Get-ByIdentity $file 'Person'
        foreach ($key in $part.Keys) { if (-not $mobility.ContainsKey($key)) { $mobility[$key] = @() }; $mobility[$key] += @($part[$key]) }
    }
}

$controls = @{}   # identité|règle -> contrôle compensatoire de la dérogation
$exceptionsFile = Join-Path $SourcePath 'sod-exceptions.json'
if (Test-Path -LiteralPath $exceptionsFile) {
    foreach ($item in (Get-Content -LiteralPath $exceptionsFile -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })) {
        if ($idOf.ContainsKey($item.Person)) { $controls["$($idOf[$item.Person])|$($item.RuleName)"] = $item.CompensatingControl }
    }
}

function ConvertTo-Factor([string]$Type, [string]$Label, [int]$Points, [int]$Residual, [string[]]$Sources, [string]$Detail) {
    [ordered]@{ type = $Type; label = $Label; points = $Points; residualPoints = $Residual; sources = @($Sources); detail = $Detail }
}

# Décisions prises après la campagne (releves\sod-decisions.json) : règle validée et dérogation datée. La campagne
# close reste inchangée ; la dérogation est évaluée à la date du relevé, expirée elle redevient un retard.
$decisions = @{}
$decisionsFile = Join-Path $SourcePath 'releves\sod-decisions.json'
if (Test-Path -LiteralPath $decisionsFile) {
    foreach ($item in (Get-Content -LiteralPath $decisionsFile -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })) {
        if ($idOf.ContainsKey($item.Person)) { $decisions["$($idOf[$item.Person])|$($item.RuleName)"] = $item }
    }
}

$results = foreach ($identity in $identities) {
    $id = $identity.identityId
    $factors = New-Object System.Collections.ArrayList
    $recommendations = New-Object System.Collections.ArrayList
    $exceptions = New-Object System.Collections.ArrayList

    # Accès : ceux de la campagne et ceux du relevé ; « retiré » = révocation vérifiée ou absent du relevé
    $lines = @($campaign[$id] | Where-Object { $_ })
    $revoked = @{}
    foreach ($row in @($verified[$id] | Where-Object { $_ -and $_.Status -eq 'Vérifiée' })) { $revoked["$($row.Application):$($row.Role)"] = $true }
    $overdue = @{}
    foreach ($row in @($verified[$id] | Where-Object { $_ -and $_.Status -eq 'Hors délai' })) { $overdue["$($row.Application):$($row.Role)"] = $row }
    $present = if ($membership) { $membership[$id] } else { $null }
    $keys = @($lines | ForEach-Object { "$($_.Application):$($_.Role)" })
    if ($present) { $keys += @($present.Keys) }
    $gone = @{}
    $accesses = @(foreach ($key in (Get-OrdinalSort @($keys | Select-Object -Unique))) {
        $line = @($lines | Where-Object { "$($_.Application):$($_.Role)" -eq $key }) | Select-Object -First 1
        $application = if ($line) { $line.Application } else { $auditAccess[$key].Application }
        $role = if ($line) { $line.Role } else { $auditAccess[$key].Role }
        $level = if ($line) { $line.AppCriticality } elseif ($appCriticality.ContainsKey($application)) { $appCriticality[$application] } else { 'Non classée' }
        $removed = [bool]($revoked[$key] -or ($membership -and -not ($present -and $present[$key])))
        if ($removed) { $gone[$key] = $true }
        [ordered]@{ application = $application; role = $role; criticality = $level; removed = $removed; revocationVerified = [bool]$revoked[$key]; revocationOverdue = [bool]($overdue[$key] -and -not $removed); reviewer = $(if ($line) { "$($line.Reviewer)" } else { '' }) }
    })
    $current = @($accesses | Where-Object { -not $_.removed })

    # 1. Criticité des applications
    $points = [int](@($accesses | ForEach-Object { if ($criticalityPoints.ContainsKey($_.criticality)) { $criticalityPoints[$_.criticality] } else { 2 } }) | Measure-Object -Maximum).Maximum
    $residual = [int](@($current | ForEach-Object { if ($criticalityPoints.ContainsKey($_.criticality)) { $criticalityPoints[$_.criticality] } else { 2 } }) | Measure-Object -Maximum).Maximum
    if ($points) {
        $top = @($accesses | Where-Object { $criticalityPoints[$_.criticality] -eq $points } | ForEach-Object { $_.application } | Select-Object -Unique)
        [void]$factors.Add((ConvertTo-Factor 'APP_CRITICALITY' 'Application critique' $points $residual 'CertificationCampaign.csv' ((Get-OrdinalSort $top) -join ', ')))
    }

    # 2. Séparation des tâches : une fois par règle
    $rules = @{}
    foreach ($row in @($sodRows[$id] | Where-Object { $_ })) { $rules[$row.RuleName] = $row }
    $all = New-Object System.Collections.ArrayList
    $findingDates = New-Object System.Collections.ArrayList
    $remaining = New-Object System.Collections.ArrayList
    foreach ($name in (Get-OrdinalSort @($rules.Keys))) {
        $row = $rules[$name]
        $decision = $decisions["$id|$name"]
        if ($decision -and ('{0:yyyy-MM-dd}' -f [datetime]$decision.DecidedOn) -le $AsOf) {
            $end = '{0:yyyy-MM-dd}' -f [datetime]$decision.EndDate
            $row.Status = 'Validée'
            if ($row.Level -ne 'Critique') {
                # Une règle Critique n'est pas dérogeable.
                $running = $AsOf -le $end
                $row.Exception = if ($running) { "Active jusqu'au $end" } else { "Expirée le $end" }
                $row | Add-Member -NotePropertyName DueDate -NotePropertyValue $(if ($running) { '' } else { $end }) -Force
                $controls["$id|$name"] = $decision.CompensatingControl
            }
        }
        $validated = (-not $row.Status) -or ($row.Status -eq 'Validée')
        $value = if ($validated) { $sodPoints[$row.Level] } else { 2 }
        $active = $row.Exception -like 'Active*'
        [void]$all.Add([pscustomobject]@{ Name = $name; Points = $value })
        if ($row.Exception -and $row.Exception -ne 'Aucune') {
            [void]$exceptions.Add([ordered]@{ rule = $name; state = $row.Exception; effect = $(if ($active) { 'cumul ramené à 1 point' } else { 'aucun' }); compensatingControl = "$($controls["$id|$name"])" })
        }
        if ($gone[$row.Access1] -or $gone[$row.Access2]) { continue }   # cumul levé : l'un des deux accès est retiré
        if (-not $active -and $validated -and $row.DueDate) { [void]$findingDates.Add($row.DueDate) }
        [void]$remaining.Add([pscustomobject]@{ Name = $name; Points = $(if ($active) { 1 } else { $value }); Active = $active })
        [void]$sodOpenKeys.Add("$id|$name")
        if ($active) { [void]$recommendations.Add("Maintenir sous dérogation et appliquer le contrôle compensatoire : $name") }
        elseif (-not $validated) { [void]$recommendations.Add("Faire valider la règle puis justifier ou retirer le cumul : $name") }
        else { [void]$recommendations.Add("Retirer l'un des deux rôles : $($row.Access1) ou $($row.Access2)") }
    }
    if ($all.Count) {
        $best = [int](@($all | ForEach-Object Points) | Measure-Object -Maximum).Maximum
        $bestResidual = [int](@($remaining | ForEach-Object Points) | Measure-Object -Maximum).Maximum
        [void]$factors.Add((ConvertTo-Factor 'SOD' 'Séparation des tâches' $best $bestResidual 'SoD_Violations.csv' (($all | ForEach-Object Name) -join ' | ')))
        $extra = [Math]::Min(2, [Math]::Max(0, $all.Count - 1))
        $extraResidual = [Math]::Min(2, [Math]::Max(0, @($remaining | Where-Object { -not $_.Active }).Count - 1))
        if ($extra) { [void]$factors.Add((ConvertTo-Factor 'SOD_EXTRA' 'Cumuls supplémentaires' $extra $extraResidual 'SoD_Violations.csv' "$($all.Count) règles distinctes")) }
    }

    # 3. Compte à risque : le signal le plus grave
    $signals = @($dormant[$id] | Where-Object { $_ })
    if ($signals.Count) {
        $value = [int](@($signals | ForEach-Object { $accountPoints[$_.Severity] }) | Measure-Object -Maximum).Maximum
        $names = @(Get-OrdinalSort @($signals | ForEach-Object Signal | Select-Object -Unique))
        # Neutralisé : tous ses comptes sont désactivés et il ne reste aucun accès.
        $neutral = -not $current.Count -and -not @($identity.accounts | Where-Object { -not $disabled[$_] }).Count
        [void]$factors.Add((ConvertTo-Factor 'ACCOUNT_RISK' 'Compte à risque' $value $(if ($neutral) { 0 } else { $value }) 'Dormant_Accounts.csv' ($names -join ', ')))
        if ($neutral) { $names = @() }
        if ($names -contains 'Orphelin')             { [void]$recommendations.Add('Désigner un propriétaire ou désactiver le compte') }
        if ($names -contains 'Leaver encore actif')  { [void]$recommendations.Add('Désactiver le compte et retirer ses accès (départ)') }
        if ($names -contains 'Désactivé avec accès') { [void]$recommendations.Add('Retirer les accès du compte désactivé') }
        if ($names -contains 'Dormant')              { [void]$recommendations.Add("Vérifier l'usage du compte, sinon le désactiver") }
    }

    # 4. Droit privilégié : compté une fois, même vu par deux sources
    $adminPattern = 'Admin'
    $adminLines = @($accesses | Where-Object { $_.role -match $adminPattern })
    $review = @($privReview[$id] | Where-Object { $_ -and $_.PrivilegedRoles })
    # La revue des privilèges peut précéder une révocation : un rôle retiré et vérifié ne compte plus.
    $reviewRoles = @($review | ForEach-Object { $_.PrivilegedRoles -split ';' } | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)
    $revokedRoles = @($accesses | Where-Object { $_.removed } | ForEach-Object { $_.role })
    $reviewLeft = @($reviewRoles | Where-Object { $_ -notin $revokedRoles })
    if ($adminLines.Count -or $review.Count) {
        $sources = @(); $detail = @()
        if ($adminLines.Count) { $sources += 'CertificationCampaign.csv'; $detail += @($adminLines | ForEach-Object { $_.role }) }
        if ($review.Count)     { $sources += 'Privileged_Account_Review.csv'; $detail += $reviewRoles }
        $still = @($adminLines | Where-Object { -not $_.removed }).Count -or $reviewLeft.Count
        [void]$factors.Add((ConvertTo-Factor 'PRIVILEGED_ACCESS' 'Droit privilégié' 2 $(if ($still) { 2 } else { 0 }) $sources ((Get-OrdinalSort @($detail | Select-Object -Unique)) -join ', ')))
        if ($still) {
            [void]$recommendations.Add("Justifier le rôle d'administration ou passer en accès juste-à-temps")
            foreach ($finding in @($review | Where-Object { $_.Compliant -eq 'Non' } | ForEach-Object Findings | Select-Object -Unique)) { [void]$recommendations.Add($finding) }
        }
    }

    # 5. Recertification non faite sur une application Très élevé
    $late = @($untreated[$id] | Where-Object { $_ -and $_.AppCriticality -eq 'Très élevé' -and -not $gone["$($_.Application):$($_.Role)"] })
    if ($late.Count) {
        [void]$factors.Add((ConvertTo-Factor 'RECERTIFICATION_PENDING' 'Recertification non faite' 1 1 'Untreated_Actions.csv' "$($late.Count) accès Très élevé non revus"))
        [void]$recommendations.Add('Faire revoir les accès par leur propriétaire')
    }

    # 6. Accès resté après une mobilité, sans décision
    $pending = @($mobility[$id] | Where-Object { $_ -and -not $_.Decision })
    if ($pending.Count) {
        $labels = Get-OrdinalSort @($pending | ForEach-Object AccessLabel | Select-Object -Unique)
        [void]$factors.Add((ConvertTo-Factor 'MOBILITY_LEFTOVER' 'Accès non justifié après mobilité' 1 1 'MoverMicroCertification' ($labels -join ', ')))
        [void]$recommendations.Add('Décider des accès restés après la mobilité')
    }

    # 7. Révocation décidée, non appliquée à l'échéance
    $lateRevocations = @($accesses | Where-Object { $_.revocationOverdue })
    if ($lateRevocations.Count) {
        $roles = (Get-OrdinalSort @($lateRevocations | ForEach-Object { $_.role })) -join ', '
        $due = @(Get-OrdinalSort @($overdue.Values | ForEach-Object DueDate))[0]
        [void]$factors.Add((ConvertTo-Factor 'REVOCATION_OVERDUE' 'Révocation hors délai' 2 2 'Remediation_Verification.csv' "$roles (échéance du $due)"))
        [void]$recommendations.Insert(0, "Appliquer la révocation décidée, en retard depuis le $($due) : $roles")
    }

    $inherent = [int](@($factors | ForEach-Object { $_.points }) | Measure-Object -Sum).Sum
    $final = [int](@($factors | ForEach-Object { $_.residualPoints }) | Measure-Object -Sum).Sum
    $level = Get-Level $final
    $inherentLevel = Get-Level $inherent
    $override = ''
    $orphan = @($signals | Where-Object Signal -eq 'Orphelin').Count -gt 0
    if ($orphan -and @($factors | Where-Object { $_.type -eq 'PRIVILEGED_ACCESS' -and $_.residualPoints }).Count) {
        $level = 'CRITICAL'; $inherentLevel = 'CRITICAL'
        $override = "Compte orphelin détenant un rôle d'administration : personne n'en répond."
    }
    foreach ($row in @($verified[$id] | Where-Object { $_ -and $_.Status -in 'En attente', 'Hors délai' })) {
        if ($row.DueDate -and -not $gone["$($row.Application):$($row.Role)"]) { [void]$findingDates.Add($row.DueDate) }
    }
    $delay = Get-Delay $id $level @($findingDates)
    $why = @($factors | Where-Object { $_.residualPoints } | Sort-Object @{ Expression = { $_.residualPoints }; Descending = $true }, @{ Expression = { $_.type } } |
        ForEach-Object { "$($_.label) (+$($_.residualPoints))" })

    [ordered]@{
        identityId      = $id
        displayName     = $identity.displayName
        identityType    = $identity.identityType
        status          = $identity.status
        department      = $identity.department
        matching        = $identity.matching
        accounts        = @($identity.accounts)
        inherentScore   = $inherent
        inherentLevel   = $inherentLevel
        residualScore   = $final
        level           = $level
        override        = $override
        levelSince      = $delay.since
        levelDueDate    = $delay.levelDue
        dueDate         = $delay.due
        delayOverdue    = $delay.overdue
        decider         = $deciders[$level]
        summary         = $(if ($why.Count) { $why -join ', ' } else { 'Aucun facteur de risque relevé' })
        factors         = @($factors)
        exceptions      = @($exceptions)
        recommendations = @($recommendations | Select-Object -Unique)
        accesses        = @($accesses)
    }
}

# --- Classement : niveau, puis score résiduel, puis nombre de facteurs, puis identifiant ---
$byId = @{}
foreach ($r in $results) { $byId[$r.identityId] = $r }
$keys = Get-OrdinalSort @($results | ForEach-Object {
    '{0}|{1:D3}|{2:D2}|{3}' -f (9 - $levelRank[$_.level]), (999 - $_.residualScore), (99 - @($_.factors | Where-Object { $_.residualPoints }).Count), $_.identityId
})
$rank = 0
$ranked = @(foreach ($key in $keys) {
    $item = $byId[$key.Split('|', 4)[3]]
    $rank++
    $item.Insert(0, 'rank', $rank)
    $item
})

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

$byLevel = [ordered]@{}
foreach ($level in 'CRITICAL', 'HIGH', 'MEDIUM', 'LOW') { $byLevel[$level] = @($ranked | Where-Object { $_.level -eq $level }).Count }
$output = [ordered]@{
    asOf       = $AsOf
    model      = [ordered]@{ version = 1; thresholds = $thresholds; override = 'compte orphelin avec rôle d''administration : CRITICAL' }
    summary    = [ordered]@{
        identities        = $ranked.Count
        byLevel           = $byLevel
        sodOpen           = $sodOpenKeys.Count
        sodViolations     = @($sodRows.Values | ForEach-Object { $_ } | ForEach-Object { "$($_.Person)|$($_.RuleName)" } | Select-Object -Unique).Count
        privilegedAtRisk  = @($ranked | Where-Object { $_.level -in 'CRITICAL', 'HIGH' -and @($_.factors | Where-Object { $_.type -eq 'PRIVILEGED_ACCESS' -and $_.residualPoints }).Count }).Count
        toReview          = @($ranked | Where-Object { $_.matching -eq 'a_revoir' }).Count
        revocationsOverdue = @($ranked | ForEach-Object { $_.accesses } | Where-Object { $_.revocationOverdue }).Count
        delaysOverdue     = @($ranked | Where-Object { $_.delayOverdue }).Count
    }
    campaigns  = $campaignSeries
    identities = $ranked
}

$folder = Split-Path $OutputPath -Parent
if ($folder -and -not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
[IO.File]::WriteAllText($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath),
    (($output | ConvertTo-Json -Depth 8) + "`n"), (New-Object Text.UTF8Encoding $false))
# Copie chargée par la page (ouverte aussi depuis le disque, sans serveur) et historique : un point par
# relevé, jamais reconstitué après coup.
$utf8 = New-Object Text.UTF8Encoding $false
$full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
$folder = Split-Path $full -Parent
$historyFile = Join-Path $folder 'history.json'
$releve = if ($RelevePath) { Split-Path $RelevePath -Leaf } else { $AsOf }
$points = @()
if (Test-Path -LiteralPath $historyFile) { $points = @(Get-Content -LiteralPath $historyFile -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ } | Where-Object { $(if ($_.releve) { $_.releve } else { $_.asOf }) -ne $releve }) }
$points += [pscustomobject][ordered]@{ releve = $releve; asOf = $AsOf; identities = $ranked.Count; critical = $byLevel.CRITICAL; high = $byLevel.HIGH; medium = $byLevel.MEDIUM; low = $byLevel.LOW; revocationsOverdue = $output.summary.revocationsOverdue
    averageScore = [math]::Round([double](($ranked | ForEach-Object { $_.residualScore } | Measure-Object -Average).Average), 2) }
$points = @($points | Sort-Object @{ Expression = { if ($_.releve) { $_.releve } else { $_.asOf } } })
$historyJson = ConvertTo-Json -InputObject $points -Depth 3
[IO.File]::WriteAllText($historyFile, $historyJson + "`n", $utf8)
[IO.File]::WriteAllText((Join-Path $folder 'identity-risk.js'),
    "// Généré par accessrisk/Get-IdentityRisk.ps1 : ne pas modifier.`nwindow.ACCESSRISK = " + ($output | ConvertTo-Json -Depth 8 -Compress) + ";`nwindow.ACCESSRISK_HISTORY = " + (ConvertTo-Json -InputObject $points -Depth 3 -Compress) + ";`n", $utf8)

Write-Host ("{0} identités : {1} critiques, {2} élevées, {3} modérées, {4} faibles -> {5}" -f `
    $ranked.Count, $byLevel.CRITICAL, $byLevel.HIGH, $byLevel.MEDIUM, $byLevel.LOW, $OutputPath)
