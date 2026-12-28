# Indicateurs du dashboard Access Risk.
#  1. Recalculés à partir des dépôts voisins, ils doivent reproduire exactement docs/data (sauf l'heure
#     de génération) : les chiffres publiés sont bien ceux que produisent les scripts.
#  2. Le README ne doit pas contredire les données publiées : badges et camembert de la campagne.

BeforeDiscovery {
    $parent = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $siblings = 'IAM-Access-Recertification', 'LDAP-App-Role-Audit', 'IAM-JIT-PAM', 'IAM-JML-Lifecycle', 'Okta-SSO-Debug-Lab'
    $missing = @($siblings | Where-Object { -not (Test-Path (Join-Path $parent $_)) })
}

BeforeAll {
    $Root = Split-Path $PSScriptRoot -Parent
    $Data = Join-Path $Root 'docs\data'
    function ConvertTo-Canonical($v) {
        # Forme canonique d'une valeur JSON : les nombres comparés comme des nombres (Windows
        # PowerShell 5.1 écrit 50 là où PowerShell 7 écrit 50.0 pour la même valeur).
        if ($null -eq $v) { return 'null' }
        if ($v -is [string]) { return '"' + $v + '"' }
        if ($v -is [bool]) { return "$v".ToLower() }
        if ($v -is [ValueType]) { return ([double]$v).ToString('R', [Globalization.CultureInfo]::InvariantCulture) }
        if ($v -is [System.Collections.IEnumerable]) { return '[' + ((@($v) | ForEach-Object { ConvertTo-Canonical $_ }) -join ',') + ']' }
        '{' + ((@($v.PSObject.Properties) | ForEach-Object { '"' + $_.Name + '":' + (ConvertTo-Canonical $_.Value) }) -join ',') + '}'
    }
    function Get-Normalized($path, [string[]]$Drop = @()) {
        $o = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($o -isnot [array]) { foreach ($p in $Drop) { $o.PSObject.Properties.Remove($p) } }
        ConvertTo-Canonical $o
    }
    $published = Get-Content "$Data\risk-metrics.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $readme = Get-Content "$Root\README.md" -Raw -Encoding UTF8
    function Get-Badge([string]$Label) {
        # Valeur d'un badge shields.io « Libellé-Valeur-couleur » du README.
        $m = [regex]::Match($readme, "img\.shields\.io/badge/$([regex]::Escape([Uri]::EscapeDataString($Label).Replace('-', '--')))-([^-?]+)-")
        if ($m.Success) { [Uri]::UnescapeDataString($m.Groups[1].Value) }
    }
}

Describe 'Indicateurs recalculés à partir des dépôts' -Skip:($missing.Count -gt 0) {
    BeforeAll {
        $out = Join-Path $TestDrive 'data'
        New-Item -ItemType Directory $out | Out-Null
        Copy-Item "$Data\history.json" $out
        # Le dernier instantané publié donne son nom et sa date : le test suit chaque nouvelle campagne.
        $last = @((Get-Content "$Data\risk-metrics.json" -Raw -Encoding UTF8 | ConvertFrom-Json).history)[-1]
        & "$Root\scripts\Get-RiskMetrics.ps1" -SnapshotLabel $last.label -SnapshotDate $last.date -OutputFolder $out 6> $null 3> $null
    }

    It 'reproduisent risk-metrics.json (hors heure de génération)' {
        Get-Normalized "$out\risk-metrics.json" 'generatedAt' | Should -BeExactly (Get-Normalized "$Data\risk-metrics.json" 'generatedAt')
    }

    It 'laissent l''historique des instantanés inchangé' {
        Get-Normalized "$out\history.json" | Should -BeExactly (Get-Normalized "$Data\history.json")
    }

    It 'publient la série des campagnes telle qu''écrite dans mesures/Campaign_Metrics.csv, point par point' {
        $csv = @(Import-Csv (Join-Path (Split-Path $Root -Parent) 'IAM-Access-Recertification\mesures\Campaign_Metrics.csv') -Encoding UTF8)
        $pub = @((Get-Content "$Data\risk-metrics.json" -Raw -Encoding UTF8 | ConvertFrom-Json).campaignSeries | ForEach-Object { $_ })
        $pub.Count | Should -Be $csv.Count
        for ($i = 0; $i -lt $csv.Count; $i++) {
            $pub[$i].campaign | Should -Be $csv[$i].Campaign
            $pub[$i].decided | Should -Be ([int]$csv[$i].Decided)
            $pub[$i].sealed | Should -Be ([bool]$csv[$i].SealManifestSha256)
        }
        $ar = @((Get-Content (Join-Path $Root 'docs\accessrisk\identity-risk.json') -Raw -Encoding UTF8 | ConvertFrom-Json).campaigns | ForEach-Object { $_ })
        $ar.campaign | Should -Be $pub.campaign
    }

    It 'publient pour la page le même contenu que le JSON' {
        $js = Get-Content "$Data\risk-metrics.js" -Raw -Encoding UTF8
        $js | Should -Match '^window\.RISK_METRICS = '
        (ConvertTo-Canonical ($js -replace '^window\.RISK_METRICS = ', '' -replace ';\s*$', '' | ConvertFrom-Json)) |
            Should -BeExactly (Get-Normalized "$Data\risk-metrics.json")
    }
}

Describe 'Le README et les données publiées concordent' {
    It 'badge <Label> = indicateur <Key>' -ForEach @(
        @{ Label = 'Violations SoD'; Key = 'sodViolations' }
        @{ Label = 'dont Critique'; Key = 'sodCritical' }
        @{ Label = 'Rôles alibi'; Key = 'alibiRoles' }
        @{ Label = 'Accès révoqués'; Key = 'revocations' }
    ) {
        Get-Badge $Label | Should -Be "$($published.kpis.$Key)"
    }

    It 'badge MFA par criticité = conformes / applications vérifiées' {
        Get-Badge 'MFA par criticité' | Should -Be "$($published.mfa.compliant)/$($published.mfa.checked) conformes"
    }

    It 'badge Identités non humaines = conformes / identités revues' {
        Get-Badge 'Identités non humaines' | Should -Be "$($published.nhi.compliant)/$($published.nhi.total) conformes"
    }

    It 'badge Identités non humaines = conformes / identités revues' {
        Get-Badge 'Identités non humaines' | Should -Be "$($published.nhi.compliant)/$($published.nhi.total) conformes"
    }

    It 'badge Sessions bastion = conformes / sessions' {
        Get-Badge 'Sessions bastion' | Should -Be "$($published.bastion.compliant)/$($published.bastion.sessions) conformes"
    }

    It 'camembert de la campagne = décisions publiées (<Name>)' -ForEach @(
        @{ Name = 'Approuvé'; Key = 'approved' }
        @{ Name = 'Révoqué'; Key = 'revoked' }
        @{ Name = 'Non traité'; Key = 'untreated' }
    ) {
        $n = $published.campaign.$Key
        # Le libellé porte des espaces insécables de fin : ils élargissent le schéma, donc le rétrécissent à l'écran.
        $pattern = '"' + [regex]::Escape("$Name ($n)") + '[\s\u00A0]*" : ' + $n
        $readme | Should -Match $pattern
    }

    It 'le dernier instantané de l''historique est celui des données publiées' {
        $last = $published.history[-1]
        $last.sodViolations | Should -Be $published.kpis.sodViolations
        $last.campaignLines | Should -Be $published.kpis.campaignLines
        $last.revocations | Should -Be $published.kpis.revocations
    }
}
