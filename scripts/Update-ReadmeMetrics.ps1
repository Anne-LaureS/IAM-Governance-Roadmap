<#
.SYNOPSIS
    Reporte dans le README les chiffres publiés : badges et camembert de la dernière campagne.

.DESCRIPTION
    Lit docs\data\risk-metrics.json. Appelé par Update-Dashboards.ps1, pour qu'un nouveau relevé ou une nouvelle
    campagne ne laisse pas le README en désaccord avec les tableaux de bord. Seuls les chiffres changent.
#>
[CmdletBinding()]
param()
$Root = Split-Path $PSScriptRoot -Parent
$m = Get-Content -LiteralPath (Join-Path $Root 'docs\data\risk-metrics.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$path = Join-Path $Root 'README.md'
$text = [IO.File]::ReadAllText($path)

$badges = @{
    'Violations SoD'             = "$($m.kpis.sodViolations)"
    'dont Critique'              = "$($m.kpis.sodCritical)"
    'Rôles alibi'                = "$($m.kpis.alibiRoles)"
    'Accès révoqués'             = "$($m.kpis.revocations)"
    'MFA par criticité'          = "$($m.mfa.compliant)/$($m.mfa.checked) conformes"
    'Identités non humaines'     = "$($m.nhi.compliant)/$($m.nhi.total) conformes"
    'Sessions bastion'           = "$($m.bastion.compliant)/$($m.bastion.sessions) conformes"
}
foreach ($label in $badges.Keys) {
    $name = [Uri]::EscapeDataString($label).Replace('-', '--')
    $pattern = "(img\.shields\.io/badge/$([regex]::Escape($name))-)[^-?]+(-)"
    $text = [regex]::Replace($text, $pattern, ('${1}' + [Uri]::EscapeDataString($badges[$label]) + '${2}'))
}

$last = @($m.history)[-1]
$day = ([datetime]$last.date).ToString('dd/MM/yyyy', [Globalization.CultureInfo]::InvariantCulture)
$spaces = [string][char]0x00A0
foreach ($slice in @{ 'Approuvé' = 'approved'; 'Révoqué' = 'revoked'; 'Non traité' = 'untreated' }.GetEnumerator()) {
    $n = $m.campaign.($slice.Value)
    $text = [regex]::Replace($text, ('("' + [regex]::Escape($slice.Key) + ' \()\d+(\)[\s' + $spaces + ']*" : )\d+'), ('${1}' + $n + '${2}' + $n))
}
$text = [regex]::Replace($text, 'pie title Décisions de la campagne \d+', "pie title Décisions de la $($last.label.ToLower())")
$text = [regex]::Replace($text, "(Répartition de la campagne de l'instantané « )[^»]+?(\s+» \()\d+ lignes, [\d/]+", ('${1}' + $last.label + '${2}' + $m.kpis.campaignLines + " lignes, $day"))
$text = [regex]::Replace($text, "(Les 4 premiers badges portent sur l'instantané « )[^»]+?(\s+» \()[\d/]+", ('${1}' + $last.label + '${2}' + $day))
[IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding($false)))
