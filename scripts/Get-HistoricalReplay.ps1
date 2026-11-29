<#
.SYNOPSIS
    Recalcule a posteriori les indicateurs des premiers instantanés qui n'avaient pas été mesurés,
    en rejouant les outils actuels sur les données de l'époque, extraites de l'historique git.

.DESCRIPTION
    Les instantanés « Lab initial » (2026-09-15) et « Lab enrichi » (2026-09-24) ont été relevés
    avant que certains indicateurs existent. Quand les données d'entrée de l'époque sont dans git,
    l'indicateur peut être recalculé ; sinon, il reste non mesurable, avec la raison.

      Indicateur                         Données nécessaires                      Lab initial   Lab enrichi
      Rôles conformes au nommage         audit des rôles                          recalculé     recalculé
      Rôle Admin sur compte nominatif    audit, inventaire des comptes, registre  impossible    recalculé
                                         des comptes techniques

    Contrôle de la reconstitution : le périmètre recalculé (applications, personnes) doit
    redonner celui publié pour chaque instantané. Les valeurs sont reportées dans
    docs\data\history.json (champ « recomputed », avec la source).

.PARAMETER RecertPath
    Clone d'IAM-Access-Recertification avec son historique complet.

.EXAMPLE
    .\scripts\Get-HistoricalReplay.ps1
#>

[CmdletBinding()]
param(
    [string]$RecertPath,
    [string]$RoleAuditPath,
    [string]$PamPath
)

$ErrorActionPreference = 'Stop'
if (-not $RecertPath)    { $RecertPath    = Join-Path $PSScriptRoot '..\..\IAM-Access-Recertification' }
if (-not $RoleAuditPath) { $RoleAuditPath = Join-Path $PSScriptRoot '..\..\LDAP-App-Role-Audit' }
if (-not $PamPath)       { $PamPath       = Join-Path $PSScriptRoot '..\..\IAM-JIT-PAM' }

$snapshots = @(
    [PSCustomObject]@{ Label = 'Lab initial'; Commit = '0282773'; Expected = @{ applications = 8; people = 21 } }
    [PSCustomObject]@{ Label = 'Lab enrichi'; Commit = 'f65dd94'; Expected = @{ applications = 20; people = 92 } }
)
$work = Join-Path ([IO.Path]::GetTempPath()) "historical-replay-$([guid]::NewGuid())"
New-Item -ItemType Directory $work | Out-Null

function Export-GitFile([string]$Commit, [string]$Path, [string]$Destination) {
    # Octet pour octet : un passage par le pipeline PowerShell réencoderait le fichier.
    Push-Location $RecertPath
    try {
        # Par cmd : sous Windows PowerShell 5.1, le message de git sur un fichier absent du commit
        # (cas attendu) deviendrait une erreur qui arrête le script.
        cmd /c "git cat-file -e $($Commit):$Path 2>nul"
        $ok = $LASTEXITCODE -eq 0
        if ($ok) { cmd /c "git show $($Commit):$Path > `"$Destination`"" }
        $ok
    } finally { Pop-Location }
}

try {
    foreach ($s in $snapshots) {
        $dir = Join-Path $work $s.Commit
        New-Item -ItemType Directory $dir | Out-Null
        if (-not (Export-GitFile $s.Commit 'sample-data/LDAP_Applications_Roles_Audit.csv' "$dir\audit.csv")) { throw "audit absent du commit $($s.Commit)" }
        $audit = @(Import-Csv "$dir\audit.csv" -Encoding UTF8)
        $apps = @($audit.Application | Sort-Object -Unique).Count
        $people = @($audit | Where-Object Role | ForEach-Object { $_.Members -split ';' } | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Sort-Object -Unique).Count
        if ($apps -ne $s.Expected.applications -or $people -ne $s.Expected.people) {
            throw "$($s.Label) : périmètre reconstitué $apps applications / $people personnes, publié $($s.Expected.applications) / $($s.Expected.people)"
        }

        & (Join-Path $RoleAuditPath 'Test-RoleNamingConvention.ps1') -AuditCsv "$dir\audit.csv" -OutputCsv "$dir\naming.csv" 6> $null | Out-Null
        $naming = @(Import-Csv "$dir\naming.csv" -Encoding UTF8)
        $ok = @($naming | Where-Object Compliant -eq 'Oui').Count

        $nominative = $null
        $hasAccounts = (Export-GitFile $s.Commit 'sample-data/Accounts_Inventory.csv' "$dir\accounts.csv") -and
                       (Export-GitFile $s.Commit 'sample-data/Technical_Accounts_Register.csv' "$dir\register.csv")
        if ($hasAccounts) {
            & (Join-Path $PamPath 'Get-PrivilegedAccountReview.ps1') -AuditCsv "$dir\audit.csv" -AccountsCsv "$dir\accounts.csv" `
                -RegisterCsv "$dir\register.csv" -OutputCsv "$dir\privileged.csv" 6> $null | Out-Null
            $nominative = @(Import-Csv "$dir\privileged.csv" -Encoding UTF8 | Where-Object { $_.Findings -like 'Compte nominatif*' }).Count
        }

        [PSCustomObject]@{
            Label                = $s.Label
            Commit               = $s.Commit
            Applications         = $apps
            People               = $people
            NamingRate           = [math]::Round(100 * $ok / $naming.Count, 1)
            NamingDetail         = "$ok sur $($naming.Count)"
            PrivilegedNominative = $nominative
        }
    }
} finally {
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
