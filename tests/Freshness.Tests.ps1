# Fraîcheur des tableaux de bord : ce qui est publié (AccessRisk, KPI du programme) doit correspondre au
# dernier relevé de l'annuaire et à la dernière campagne d'IAM-Access-Recertification. Un relevé ou une
# clôture de campagne sans mise à jour des tableaux de bord fait échouer ces tests.
# Correction : .\scripts\Update-Dashboards.ps1

BeforeDiscovery {
    $parent = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $missing = -not (Test-Path (Join-Path $parent 'IAM-Access-Recertification\releves'))
    $campaignDir = $null
    if (-not $missing) { $campaignDir = @(Get-ChildItem (Join-Path $parent 'IAM-Access-Recertification') -Directory | Where-Object { $_.Name -match '^campagne-\d+$' -and (Test-Path (Join-Path $_.FullName 'CertificationCampaign.csv')) }) | Select-Object -Last 1 }
}

BeforeAll {
    $Root = Split-Path $PSScriptRoot -Parent
    $Recert = Join-Path (Split-Path $Root -Parent) 'IAM-Access-Recertification'
    $releve = @(Get-ChildItem (Join-Path $Recert 'releves') -Directory | Where-Object { $_.Name -match '^\d{4}-\d{2}-\d{2}(-\d+)?$' } | Sort-Object Name) | Select-Object -Last 1
    $campaignDir = @(Get-ChildItem $Recert -Directory | Where-Object { $_.Name -match '^campagne-\d+$' -and (Test-Path (Join-Path $_.FullName 'CertificationCampaign.csv')) } |
        Sort-Object { [int]($_.Name -replace '\D', '') }) | Select-Object -Last 1
    $metrics = Get-Content (Join-Path $Root 'docs\data\risk-metrics.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $risk = Get-Content (Join-Path $Root 'docs\accessrisk\identity-risk.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $arHistory = @(Get-Content (Join-Path $Root 'docs\accessrisk\history.json') -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
    $kpiHistory = @(Get-Content (Join-Path $Root 'docs\data\history.json') -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
}

Describe 'Tableaux de bord à jour du dernier relevé et de la dernière campagne' -Skip:$missing {
    It 'AccessRisk porte sur le dernier relevé' {
        $risk.asOf | Should -Be $releve.Name.Substring(0, 10)
        $arHistory[-1].releve | Should -Be $releve.Name
    }
    It 'AccessRisk garde l''état « Au départ » (au moins deux points, le premier plus ancien que le dernier)' {
        $arHistory.Count | Should -BeGreaterThan 1
        [datetime]$arHistory[0].asOf | Should -BeLessThan ([datetime]$arHistory[-1].asOf)
    }
    It 'les KPI portent sur la dernière campagne' -Skip:(-not $campaignDir) {
        $rows = @(Import-Csv (Join-Path $campaignDir.FullName 'CertificationCampaign.csv'))
        $metrics.kpis.campaignLines | Should -Be $rows.Count
        $metrics.campaign.approved | Should -Be @($rows | Where-Object { $_.Decision.Trim().ToLower() -eq 'approve' }).Count
        $metrics.campaign.revoked | Should -Be @($rows | Where-Object { $_.Decision.Trim().ToLower() -eq 'revoke' }).Count
    }
    It 'le dernier instantané des KPI est celui de la dernière campagne, daté du dernier relevé' -Skip:(-not $campaignDir) {
        $kpiHistory[-1].label | Should -Be ('Campagne ' + ($campaignDir.Name -replace '\D', ''))
        $kpiHistory[-1].date | Should -Be $releve.Name.Substring(0, 10)
    }
    It 'les KPI conservent les instantanés précédents (état « Au départ »)' {
        $kpiHistory.Count | Should -BeGreaterThan 1
        @($kpiHistory | Where-Object label -eq 'Archétypes complets').Count | Should -Be 1
    }
    It 'les cumuls SoD encore présents publiés par les deux tableaux de bord concordent' {
        $risk.summary.sodOpen | Should -Be $metrics.kpis.sodViolations
    }
}