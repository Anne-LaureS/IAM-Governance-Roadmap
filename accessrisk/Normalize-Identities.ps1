#requires -Version 5.1
<#
.SYNOPSIS
    AccessRisk : rapproche les comptes et les noms vus dans les sources IAM en une identité par personne.

.DESCRIPTION
    Règles, dans l'ordre (voir CONCEPTION.md, section 3) :
      1. le login du référentiel RH sert de clé ;
      2. un compte d'administration est rattaché à la personne désignée comme propriétaire, qu'elle
         ait ou non un compte nominatif ;
      3. « Nom (login) » : le login entre parenthèses prime sur le nom ;
      4. un nom seul n'est accepté que s'il désigne un seul compte du référentiel ;
      5. tout ce qui n'est pas rapproché devient une identité « à revoir », jamais fusionnée sur la
         ressemblance des noms.
    Les comptes de service, de test et intégrés du référentiel ne sont pas des personnes : ils sont
    listés à part (revue des identités non humaines).

.PARAMETER SourcePath
    Dossier d'IAM-Access-Recertification.

.PARAMETER PamPath
    Dossier d'IAM-JIT-PAM.

.PARAMETER OutputPath
    Fichier JSON produit.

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
    [string]$RelevePath,
    [string]$AsOf
)

$ErrorActionPreference = 'Stop'
if (-not $SourcePath) { $SourcePath = Join-Path $PSScriptRoot '..\..\IAM-Access-Recertification' }
if (-not $PamPath)    { $PamPath = Join-Path $PSScriptRoot '..\..\IAM-JIT-PAM' }
if (-not $OutputPath) { $OutputPath = Join-Path $PSScriptRoot 'data\identities.json' }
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

function Read-Source([string]$Path) {
    if (Test-Path -LiteralPath $Path) { Import-Csv -LiteralPath $Path -Encoding UTF8 }
    else { Write-Warning "Source absente, ignorée : $Path" }
}

function Get-OrdinalSort([string[]]$Values) {
    # Tri ordinal : Windows PowerShell 5.1 et PowerShell 7 ne trient pas les chaînes à l'identique.
    $copy = @($Values)
    [Array]::Sort($copy, [StringComparer]::OrdinalIgnoreCase)
    $copy
}

# --- Annuaire de référence : référentiel RH, complété par l'inventaire des comptes ---
$hrFile = Join-Path $SourcePath 'sample-data\HR_Referential.csv'
if (-not (Test-Path -LiteralPath $hrFile)) { throw "Référentiel RH introuvable : $hrFile" }
$hr = @{}          # login -> ligne RH (clés insensibles à la casse)
$loginsByName = @{} # nom -> logins
foreach ($row in (Import-Csv -LiteralPath $hrFile -Encoding UTF8)) {
    $hr[$row.SamAccountName] = $row
    if (-not $loginsByName.ContainsKey($row.Name)) { $loginsByName[$row.Name] = New-Object System.Collections.ArrayList }
    [void]$loginsByName[$row.Name].Add($row.SamAccountName)
}
$adminByOwner = @{} # propriétaire sans compte nominatif -> l'un de ses comptes d'administration
foreach ($row in $hr.Values) {
    if ($row.Type -eq 'Admin' -and $row.Owner -and -not $loginsByName.ContainsKey($row.Owner)) { $adminByOwner[$row.Owner] = $row.SamAccountName }
}
$known = @{}
foreach ($login in $hr.Keys) { $known[$login] = $true }
foreach ($row in @(Read-Source (Join-Path $SourcePath 'sample-data\Accounts_Inventory.csv'))) { $known[$row.SamAccountName] = $true }

function Resolve-Reference([string]$Text) {
    # Renvoie le login désigné par une chaîne d'une source, ou $null dans Login si le nom est ambigu.
    $value = $Text.Trim()
    $inBrackets = if ($value -match '\(([^()\s]+)\)$') { $Matches[1] } else { $null }
    if ($inBrackets -and $known.ContainsKey($inBrackets)) { return [pscustomobject]@{ Login = $inBrackets; Found = $true } }
    if ($known.ContainsKey($value)) { return [pscustomobject]@{ Login = $value; Found = $true } }
    if ($loginsByName.ContainsKey($value)) {
        if ($loginsByName[$value].Count -eq 1) { return [pscustomobject]@{ Login = $loginsByName[$value][0]; Found = $true } }
        return [pscustomobject]@{ Login = $value; Found = $false }   # homonymes : on ne choisit pas
    }
    if ($adminByOwner.ContainsKey($value)) { return [pscustomobject]@{ Login = $adminByOwner[$value]; Found = $true } }
    # Inconnu des deux annuaires : la chaîne entière sert de clé. Ce qui est entre parenthèses n'est pas
    # forcément un login (« (consultante) ») et ne doit pas réunir deux personnes.
    [pscustomobject]@{ Login = $value; Found = $false }
}

function Get-IdentityKey([string]$Login) {
    # Compte d'administration -> la personne propriétaire : son compte nominatif s'il existe et s'il est
    # unique, sinon la personne elle-même (« owner:Nom »). Des homonymes laissent le compte à revoir.
    $row = $hr[$Login]
    if (-not ($row -and $row.Type -eq 'Admin' -and $row.Owner)) { return $Login }
    if (-not $loginsByName.ContainsKey($row.Owner)) { return "owner:$($row.Owner)" }
    $owners = @($loginsByName[$row.Owner] | Where-Object { $hr[$_].Type -eq 'Employee' })
    if ($owners.Count -eq 1) { return $owners[0] }
    $Login
}

$identities = @{}  # login canonique -> identité
$excluded = @{}    # login -> type (comptes non humains)

function Add-Account([string]$Login, [string]$Alias, [string]$Source, [bool]$Found) {
    $key = Get-IdentityKey $Login
    $row = $hr[$key]
    if ($row -and $row.Type -in 'Service', 'Test', 'Builtin') { $excluded[$row.SamAccountName] = $row.Type; return }
    if (-not $identities.ContainsKey($key)) {
        $ownerOnly = $key.StartsWith('owner:')
        $isPerson = [bool]($ownerOnly -or ($row -and $row.Type -eq 'Employee'))
        if ($ownerOnly) { $row = $hr[$Login] }   # statut et service portés par le compte d'administration
        $identities[$key] = @{
            identityId   = if ($ownerOnly) { $null } elseif ($row) { $row.SamAccountName } else { $key }
            displayName  = if ($ownerOnly) { $row.Owner } elseif ($row) { $row.Name } elseif ($Alias) { $Alias -replace '\s*\([^()]*\)$', '' } else { $key }
            identityType = if ($isPerson) { 'Employee' } else { 'Unknown' }
            status       = if ($row) { $row.Status } else { 'Unknown' }
            department   = if ($row) { $row.Department } else { '' }
            matching     = if ($isPerson -and $Found) { 'referentiel' } else { 'a_revoir' }
            accounts     = @{}
            aliases      = @{}
            sources      = @{}
        }
    }
    $identity = $identities[$key]
    $account = if ($hr.ContainsKey($Login)) { $hr[$Login].SamAccountName } else { $Login }
    $identity.accounts[$account] = $true
    if ($Alias) { $identity.aliases[$Alias] = $true }
    if ($Source) { $identity.sources[$Source] = $true }
}

# --- Toutes les personnes du référentiel, avec ou sans accès, et leurs comptes d'administration ---
foreach ($login in @($hr.Keys)) { Add-Account $login $null $null $true }

# --- Ce que chaque source appelle une personne ou un compte ---
$sources = @(
    @{ Path = Join-Path $SourcePath 'CertificationCampaign.csv'; Column = 'Person' }
    @{ Path = Join-Path $SourcePath 'SoD_Violations.csv';        Column = 'Person' }
    @{ Path = Join-Path $SourcePath 'Untreated_Actions.csv';     Column = 'Person' }
    @{ Path = Join-Path $SourcePath 'Remediation_Actions.csv';   Column = 'Person' }
    @{ Path = Join-Path $SourcePath 'Dormant_Accounts.csv';      Column = 'SamAccountName' }
    @{ Path = Join-Path $PamPath 'Privileged_Account_Review.csv'; Column = 'SamAccountName' }
)
$mobility = Join-Path $SourcePath 'micro-certifications'
if (Test-Path -LiteralPath $mobility) {
    $files = Get-OrdinalSort @(Get-ChildItem -LiteralPath $mobility -Filter 'MoverMicroCertification*.csv' | ForEach-Object FullName)
    foreach ($file in $files) { $sources += @{ Path = $file; Column = 'Person' } }
}
if ($RelevePath) { $sources += @{ Path = Join-Path $RelevePath 'Audit_ResolveNested.csv'; Column = 'Members'; Split = ';' } }
$exceptions = Join-Path $SourcePath 'sod-exceptions.json'

foreach ($source in $sources) {
    $name = Split-Path $source.Path -Leaf
    foreach ($row in @(Read-Source $source.Path)) {
        $values = @($row.($source.Column))
        if ($source.Split) { $values = @($values -split $source.Split) }
        foreach ($value in $values) {
            $text = "$value".Trim()
            if (-not $text) { continue }
            $ref = Resolve-Reference $text
            Add-Account $ref.Login $text $name $ref.Found
        }
    }
}
if (Test-Path -LiteralPath $exceptions) {
    foreach ($item in (Get-Content -LiteralPath $exceptions -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })) {
        $ref = Resolve-Reference $item.Person
        Add-Account $ref.Login $item.Person 'sod-exceptions.json' $ref.Found
    }
}

$byId = @{}
foreach ($i in $identities.Values) {
    $id = if ($i.identityId) { $i.identityId } else { @(Get-OrdinalSort @($i.accounts.Keys))[0] }
    $byId[$id] = $i
}
$list = @(foreach ($id in (Get-OrdinalSort @($byId.Keys))) {
    $i = $byId[$id]
    [ordered]@{
        identityId   = $id
        displayName  = $i.displayName
        identityType = $i.identityType
        status       = $i.status
        department   = $i.department
        matching     = $i.matching
        accounts     = @(Get-OrdinalSort @($i.accounts.Keys))
        aliases      = @(Get-OrdinalSort @($i.aliases.Keys))
        sources      = @(Get-OrdinalSort @($i.sources.Keys))
    }
})
$nonHuman = @(foreach ($login in (Get-OrdinalSort @($excluded.Keys))) { [ordered]@{ account = $login; type = $excluded[$login] } })
$result = [ordered]@{
    asOf       = $AsOf
    counts     = [ordered]@{
        identities          = $list.Count
        toReview            = @($list | Where-Object { $_.matching -eq 'a_revoir' }).Count
        attachedAccounts    = [int](@($list | ForEach-Object { $_.accounts.Count - 1 }) | Measure-Object -Sum).Sum
        excludedNonHuman    = $nonHuman.Count
    }
    identities = $list
    excluded   = $nonHuman
}

$folder = Split-Path $OutputPath -Parent
if ($folder -and -not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
[IO.File]::WriteAllText($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath),
    (($result | ConvertTo-Json -Depth 6) + "`n"), (New-Object Text.UTF8Encoding $false))
Write-Host ("{0} identités, {1} à revoir, {2} comptes rattachés, {3} comptes non humains écartés -> {4}" -f `
    $result.counts.identities, $result.counts.toReview, $result.counts.attachedAccounts, $result.counts.excludedNonHuman, $OutputPath)
