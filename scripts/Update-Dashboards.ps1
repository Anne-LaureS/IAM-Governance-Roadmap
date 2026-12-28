<#
.SYNOPSIS
    Met à jour d'un coup tous les tableaux de bord (AccessRisk et KPI du programme) depuis les dépôts voisins.

.DESCRIPTION
    À lancer après chaque relevé de l'annuaire ou clôture de campagne. Le script retrouve seul :
      - le relevé le plus récent d'IAM-Access-Recertification (releves\AAAA-MM-JJ[-n]) ;
      - la campagne la plus récente (dossier campagne-N, sinon les fichiers à la racine) ;
    puis enchaîne Get-IdentityRisk.ps1 (AccessRisk) et Get-RiskMetrics.ps1 (KPI) avec un instantané
    « Campagne N » daté du relevé. Les instantanés précédents (l'état « Au départ ») ne sont jamais
    écrasés : un instantané de même nom est remplacé, les autres sont conservés.
    Le test tests\Freshness.Tests.ps1 échoue si les données publiées ne correspondent pas au dernier
    relevé et à la dernière campagne : un tableau de bord périmé ne passe plus la CI.

.PARAMETER RecertPath
    Dossier d'IAM-Access-Recertification (..\IAM-Access-Recertification par défaut).

.EXAMPLE
    .\scripts\Update-Dashboards.ps1
#>
[CmdletBinding()]
param([string]$RecertPath)

$Root = Split-Path $PSScriptRoot -Parent
if (-not $RecertPath) { $RecertPath = Join-Path $Root '..\IAM-Access-Recertification' }
$RecertPath = (Resolve-Path $RecertPath).Path

$releve = @(Get-ChildItem (Join-Path $RecertPath 'releves') -Directory | Where-Object { $_.Name -match '^\d{4}-\d{2}-\d{2}(-\d+)?$' } | Sort-Object Name) | Select-Object -Last 1
if (-not $releve) { throw "Aucun relevé dans $RecertPath\releves : lancer New-Releve.ps1 d'abord." }
$date = $releve.Name.Substring(0, 10)

$campaign = @(Get-ChildItem $RecertPath -Directory | Where-Object { $_.Name -match '^campagne-(\d+)$' -and (Test-Path (Join-Path $_.FullName 'CertificationCampaign.csv')) } |
    Sort-Object { [int]($_.Name -replace '\D', '') }) | Select-Object -Last 1
$label = if ($campaign) { 'Campagne ' + ($campaign.Name -replace '\D', '') } else { 'Campagne 1' }

Write-Host "Relevé : $($releve.Name) ; campagne : $label ; date : $date" -ForegroundColor Cyan
& (Join-Path $Root 'accessrisk\Get-IdentityRisk.ps1') -SourcePath $RecertPath
& (Join-Path $Root 'scripts\Get-RiskMetrics.ps1') -SourcePath $RecertPath -SnapshotLabel $label -SnapshotDate $date
& (Join-Path $Root 'scripts\Update-ReadmeMetrics.ps1')
Write-Host "Tableaux de bord à jour. Lancer les tests (Invoke-Pester tests) avant de publier." -ForegroundColor Green