# AccessRisk, moteur de risque (accessrisk/Get-IdentityRisk.ps1) :
#  1. les scénarios A à I du cahier de conception, sur un jeu expérimental ;
#  2. le jeu de données publié docs/accessrisk/identity-risk.json est reproduit depuis les dépôts voisins.

BeforeDiscovery {
    $parent = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $missing = @('IAM-Access-Recertification', 'IAM-JIT-PAM' | Where-Object { -not (Test-Path (Join-Path $parent $_)) })
}

BeforeAll {
    $Root = Split-Path $PSScriptRoot -Parent
    $Engine = Join-Path $Root 'accessrisk\Get-IdentityRisk.ps1'

    function Set-Source([string]$Path, [string[]]$Lines) { Set-Content -LiteralPath $Path -Value $Lines -Encoding UTF8 }

    function Invoke-Engine([string]$Source, [string]$Name) {
        $out = Join-Path $TestDrive "$Name.json"
        & $Engine -SourcePath $Source -PamPath "$Source\pam" -OutputPath $out -IdentitiesPath (Join-Path $TestDrive "$Name-id.json") 3> $null 6> $null
        Get-Content $out -Raw -Encoding UTF8
    }
}

Describe 'Scénarios (jeu expérimental)' {
    BeforeAll {
        $src = Join-Path $TestDrive 'src'
        New-Item -ItemType Directory -Path "$src\sample-data", "$src\pam" -Force | Out-Null
        Set-Source "$src\sample-data\HR_Referential.csv" @(
            'SamAccountName,Name,Status,Type,Owner,Department'
            foreach ($p in 'standard', 'priv', 'sod', 'dormant', 'cumul', 'derog', 'double', 'adminx', 'revoque') { "$p,P $p,Active,Employee,,IT" }
            'adm-adminx,P adminx (adm-adminx),Active,Admin,P adminx,'
            'ancien,P ancien,Left,Employee,,IT')
        Set-Source "$src\sample-data\Accounts_Inventory.csv" @('SamAccountName,Name', 'orphadmin,Orphan Admin', 'orphuser,Orphan User')
        Set-Source "$src\CertificationCampaign.csv" @(
            'Person,Application,Role,AppCriticality'
            'P standard,Intranet,Intranet-Lecture,Non sensible'
            'P priv,Coeur,Coeur-Admin,Très élevé'
            'P sod,Paie,Paie-Saisie,Très élevé'
            'P dormant,Coeur,Coeur-Admin,Très élevé'
            'P cumul,Coeur,Coeur-Admin,Très élevé'
            'P derog,Paie,Paie-Saisie,Très élevé'
            'P double,Coeur,Coeur-Admin,Très élevé'
            'P adminx,Intranet,Intranet-Lecture,Non sensible'
            'P adminx (adm-adminx),Coeur,Coeur-Admin,Très élevé'
            'P revoque,Paie,Paie-Saisie,Très élevé'
            'P revoque,Paie,Paie-Admin,Très élevé'
            'Orphan Admin (orphadmin),Coeur,Coeur-Admin,Très élevé'
            'Orphan User (orphuser),Intranet,Intranet-Lecture,Non sensible')
        Set-Source "$src\SoD_Violations.csv" @(
            'Person,RuleName,Access1,Access2,Level,Status,Exception'
            'P sod,Saisie et validation,Paie:Paie-Saisie,Paie:Paie-Valid,Critique,Validée,Aucune'
            'P cumul,Saisie et validation,Paie:Paie-Saisie,Paie:Paie-Valid,Critique,Validée,Aucune'
            'P cumul,Saisie et validation,Paie:Paie-Saisie,Paie:Paie-Valid,Critique,Validée,Aucune'
            "P derog,Saisie et validation,Paie:Paie-Saisie,Paie:Paie-Valid,Critique,Validée,Active jusqu'au 2027-01-31"
            'P revoque,Admin et saisie,Paie:Paie-Admin,Paie:Paie-Saisie,Élevé,Validée,Aucune')
        Set-Source "$src\Untreated_Actions.csv" @('Person,Application,Role,AppCriticality', 'P sod,Paie,Paie-Saisie,Très élevé', 'P cumul,Coeur,Coeur-Admin,Très élevé')
        Set-Source "$src\Remediation_Actions.csv" @('Person')
        Set-Source "$src\Remediation_Verification.csv" @('Person,Application,Role,Status', 'P revoque,Paie,Paie-Admin,Vérifiée', 'P sod,Paie,Paie-Saisie,En attente')
        Set-Source "$src\Dormant_Accounts.csv" @(
            'SamAccountName,Signal,Severity'
            'dormant,Dormant,Faible'
            'cumul,Dormant,Faible'
            'orphadmin,Orphelin,Élevée'
            'orphuser,Orphelin,Moyenne')
        Set-Source "$src\pam\Privileged_Account_Review.csv" @(
            'SamAccountName,PrivilegedRoles,Compliant,Findings'
            'double,Coeur-Admin,Non,Créer un compte dédié'
            'revoque,Paie-Admin,Non,Créer un compte dédié')
        Set-Source "$src\sod-exceptions.json" '[ { "Person": "P derog", "RuleName": "Saisie et validation", "CompensatingControl": "Revue mensuelle des journaux" } ]'

        $json = Invoke-Engine $src 'fixture'
        $result = $json | ConvertFrom-Json
        $p = @{}
        foreach ($i in $result.identities) { $p[$i.identityId] = $i }
        function Get-Points($Identity, [string]$Type) { @($Identity.factors | Where-Object type -eq $Type | ForEach-Object residualPoints) }
    }

    It 'A : accès courants sur une application non sensible, risque faible' {
        $p['standard'].level | Should -Be 'LOW'
        $p['standard'].residualScore | Should -Be 1
    }

    It 'B : rôle d''administration sur application Très élevé sans autre signal, 5 points' {
        $p['priv'].residualScore | Should -Be 5
        Get-Points $p['priv'] 'PRIVILEGED_ACCESS' | Should -Be 2
    }

    It 'C : cumul SoD critique sur application Très élevé, au moins Élevé avec un second facteur' {
        $p['sod'].level | Should -Be 'HIGH'
        $p['sod'].residualScore | Should -Be 9
    }

    It 'D : compte dormant avec rôle d''administration, les deux facteurs apparaissent' {
        Get-Points $p['dormant'] 'ACCOUNT_RISK' | Should -Be 1
        Get-Points $p['dormant'] 'PRIVILEGED_ACCESS' | Should -Be 2
    }

    It 'E : plusieurs facteurs cumulés priment sur chacun pris seul' {
        $p['cumul'].level | Should -Be 'CRITICAL'
        $p['cumul'].rank | Should -BeLessThan $p['sod'].rank
    }

    It 'F : une dérogation active abaisse le risque résiduel, pas le risque inhérent' {
        $p['derog'].inherentScore | Should -Be 8
        $p['derog'].residualScore | Should -Be 4
        $p['derog'].exceptions[0].compensatingControl | Should -Be 'Revue mensuelle des journaux'
    }

    It 'G : un même fait vu par deux sources compte une fois' {
        Get-Points $p['double'] 'PRIVILEGED_ACCESS' | Should -Be 2
        @($p['double'].factors | Where-Object type -eq 'PRIVILEGED_ACCESS').sources.Count | Should -Be 2
        @($p['cumul'].factors | Where-Object type -eq 'SOD_EXTRA') | Should -BeNullOrEmpty
    }

    It 'H : un compte d''administration et le compte nominatif font une seule personne' {
        $p.ContainsKey('adm-adminx') | Should -BeFalse
        @($p['adminx'].accesses).Count | Should -Be 2
        $p['adminx'].residualScore | Should -Be 5
    }

    It 'I : une révocation vérifiée abaisse le risque résiduel, pas le risque inhérent' {
        $p['revoque'].inherentScore | Should -Be 9
        $p['revoque'].residualScore | Should -Be 3
    }

    It 'une révocation encore en attente ne change rien' {
        $p['sod'].residualScore | Should -Be $p['sod'].inherentScore
    }

    It 'classe Critique un compte orphelin avec rôle d''administration, et dit pourquoi' {
        $p['orphadmin'].residualScore | Should -BeLessThan 12
        $p['orphadmin'].level | Should -Be 'CRITICAL'
        $p['orphadmin'].override | Should -Match 'orphelin'
    }

    It 'ne force pas le niveau d''un compte orphelin sans rôle d''administration' {
        $p['orphuser'].level | Should -Be 'LOW'
        $p['orphuser'].override | Should -BeNullOrEmpty
    }

    It 'explique chaque score : la somme des facteurs est le score' {
        foreach ($i in $result.identities) {
            [int](@($i.factors | ForEach-Object residualPoints) | Measure-Object -Sum).Sum | Should -Be $i.residualScore -Because $i.identityId
            [int](@($i.factors | ForEach-Object points) | Measure-Object -Sum).Sum | Should -Be $i.inherentScore -Because $i.identityId
            $i.summary | Should -Not -BeNullOrEmpty
        }
    }

    It 'donne le même résultat à chaque exécution' {
        Invoke-Engine (Join-Path $TestDrive 'src') 'fixture2' | Should -BeExactly $json
    }
}

Describe 'Relevé daté de l''annuaire (jeu expérimental)' {
    BeforeAll {
        $src = Join-Path $TestDrive 'releve'
        New-Item -ItemType Directory -Path "$src\sample-data", "$src\pam", "$src\releves\2026-12-16", "$src\releves\2026-12-01" -Force | Out-Null
        Set-Source "$src\sample-data\HR_Referential.csv" @('SamAccountName,Name,Status,Type,Owner,Department', 'retard,P retard,Active,Employee,,IT', 'retire,P retire,Active,Employee,,IT', 'ajout,P ajout,Active,Employee,,IT')
        Set-Source "$src\app-criticality.json" '{ "Applications": [ { "Application": "Paie", "Criticality": "Très élevé" } ] }'
        Set-Source "$src\CertificationCampaign.csv" @(
            'Person,Application,Role,AppCriticality'
            'P retard,Paie,Paie-Saisie,Très élevé'
            'P retard,Paie,Paie-Valid,Très élevé'
            'P retire,Paie,Paie-Saisie,Très élevé'
            'P retire,Paie,Paie-Valid,Très élevé')
        Set-Source "$src\SoD_Violations.csv" @(
            'Person,RuleName,Access1,Access2,Level,Status,Exception'
            'P retard,Saisie et validation,Paie:Paie-Saisie,Paie:Paie-Valid,Critique,Validée,Aucune'
            'P retire,Saisie et validation,Paie:Paie-Saisie,Paie:Paie-Valid,Critique,Validée,Aucune')
        Set-Source "$src\releves\2026-12-16\Audit_ResolveNested.csv" @(
            'Application,Role,Members'
            'Paie,Paie-Saisie,P retard; P retire'
            'Paie,Paie-Valid,P retard'
            'Paie,Paie-Admin,P ajout')
        Set-Source "$src\releves\2026-12-16\Remediation_Verification.csv" @(
            'Person,Application,Role,Status,DueDate'
            'P retard,Paie,Paie-Saisie,Hors délai,2026-12-13'
            'P retard,Paie,Paie-Valid,Hors délai,2026-12-13')
        $result = Invoke-Engine $src 'releve' | ConvertFrom-Json
        $p = @{}
        foreach ($i in $result.identities) { $p[$i.identityId] = $i }
    }

    It 'prend le relevé le plus récent et sa date' { $result.asOf | Should -Be '2026-12-16' }

    It 'ajoute 2 points une seule fois pour les révocations hors délai, et les recommande en premier' {
        $late = @($p['retard'].factors | Where-Object type -eq 'REVOCATION_OVERDUE')
        $late.Count | Should -Be 1
        $late[0].residualPoints | Should -Be 2
        $p['retard'].residualScore | Should -Be 10
        $p['retard'].recommendations[0] | Should -Match 'en retard depuis le 2026-12-13'
        $result.summary.revocationsOverdue | Should -Be 2
    }

    It 'un accès retiré de l''annuaire ne compte plus dans le risque résiduel, même hors campagne' {
        $p['retire'].inherentScore | Should -Be 8
        $p['retire'].residualScore | Should -Be 3
        @($p['retire'].accesses | Where-Object removed).role | Should -Be 'Paie-Valid'
    }

    It 'un accès apparu depuis la campagne est évalué' {
        $p['ajout'].residualScore | Should -Be 5
    }
}

Describe 'Délais de traitement (jeu expérimental)' {
    BeforeAll {
        $src = Join-Path $TestDrive 'delai'
        New-Item -ItemType Directory -Path "$src\sample-data", "$src\pam" -Force | Out-Null
        Set-Source "$src\sample-data\HR_Referential.csv" @('SamAccountName,Name,Status,Type,Owner,Department', 'sod,P sod,Active,Employee,,IT', 'simple,P simple,Active,Employee,,IT')
        Set-Source "$src\sample-data\Accounts_Inventory.csv" @('SamAccountName,Name')
        Set-Source "$src\CertificationCampaign.csv" @('Person,Application,Role,AppCriticality', 'P sod,Coeur,Coeur-Saisie,Très élevé', 'P simple,Intranet,Intranet-Lecture,Non sensible')
        Set-Source "$src\SoD_Violations.csv" @('Person,RuleName,Access1,Access2,Level,Status,Exception', 'P sod,Saisie et validation,Coeur:Coeur-Saisie,Coeur:Coeur-Valid,Critique,Validée,Aucune')
        foreach ($name in 'Untreated_Actions', 'Remediation_Actions') { Set-Source "$src\$name.csv" @('Person') }
        Set-Source "$src\Remediation_Verification.csv" @('Person,Application,Role,Status')
        Set-Source "$src\Dormant_Accounts.csv" @('SamAccountName,Signal,Severity')
        Set-Source "$src\pam\Privileged_Account_Review.csv" @('SamAccountName,PrivilegedRoles,Compliant,Findings')
        $out = Join-Path $TestDrive 'delai.json'
        function Invoke-At([string]$Date) {
            & $Engine -SourcePath $src -PamPath "$src\pam" -OutputPath $out -IdentitiesPath (Join-Path $TestDrive 'delai-id.json') -AsOf $Date 3> $null 6> $null
            $data = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json
            @{ data = $data; sod = $data.identities | Where-Object identityId -eq 'sod'; simple = $data.identities | Where-Object identityId -eq 'simple' }
        }
        $first = Invoke-At '2026-01-01'
        $later = Invoke-At '2026-01-31'
        $after = Invoke-At '2026-02-01'
    }
    It 'fixe l''échéance à partir du relevé qui établit le niveau' {
        $first.sod.level | Should -Be 'MEDIUM'
        '{0:yyyy-MM-dd}' -f [datetime]$first.sod.dueDate | Should -Be '2026-01-31'
        $first.sod.decider | Should -Be 'Propriétaire de l''application'
    }
    It 'ne repousse pas l''échéance au relevé suivant, et ne la dépasse pas le jour même' {
        '{0:yyyy-MM-dd}' -f [datetime]$later.sod.dueDate | Should -Be '2026-01-31'
        $later.sod.delayOverdue | Should -BeFalse
    }
    It 'signale le délai dépassé le lendemain de l''échéance' {
        $after.sod.delayOverdue | Should -BeTrue
        $after.data.summary.delaysOverdue | Should -Be 1
    }
    It 'retient l''échéance d''un constat ouvert quand elle est plus courte, puis l''oublie avec le constat' {
        $rows = @('Person,RuleName,Access1,Access2,Level,Status,Exception,DueDate', 'P sod,Saisie et validation,Coeur:Coeur-Saisie,Coeur:Coeur-Valid,Critique,Validée,Aucune,2026-01-02')
        Set-Source "$src\SoD_Violations.csv" $rows
        $open = Invoke-At '2026-02-01'
        '{0:yyyy-MM-dd}' -f [datetime]$open.sod.dueDate | Should -Be '2026-01-02'
        $open.sod.delayOverdue | Should -BeTrue
        Set-Source "$src\SoD_Violations.csv" @($rows[0])
        (Invoke-At '2026-02-01').simple.delayOverdue | Should -BeFalse
        (Invoke-At '2026-02-01').sod.delayOverdue | Should -BeFalse
    }

    It 'applique une dérogation décidée après la campagne, puis la compte en retard une fois expirée' {
        New-Item -ItemType Directory "$src\releves" -Force | Out-Null
        Set-Source "$src\SoD_Violations.csv" @('Person,RuleName,Access1,Access2,Level,Status,Exception,DueDate', 'P sod,Saisie et validation,Coeur:Coeur-Saisie,Coeur:Coeur-Valid,Élevé,À valider,Aucune,')
        Set-Source "$src\releves\sod-decisions.json" '[ { "Person": "P sod", "RuleName": "Saisie et validation", "DecidedOn": "2026-01-01", "EndDate": "2026-03-31", "CompensatingControl": "Revue mensuelle" } ]'
        $running = Invoke-At '2026-03-31'
        $running.sod.exceptions[0].compensatingControl | Should -Be 'Revue mensuelle'
        $running.sod.inherentScore | Should -BeGreaterThan $running.sod.residualScore
        $expired = Invoke-At '2026-04-01'
        $expired.sod.exceptions[0].state | Should -BeLike 'Expirée*'
        $expired.sod.delayOverdue | Should -BeTrue
    }

    It 'ne donne pas d''échéance à une identité au risque faible' {
        $first.simple.level | Should -Be 'LOW'
        $first.simple.dueDate | Should -BeNullOrEmpty
    }
}

Describe 'Risque des identités du lab' -Skip:($missing.Count -gt 0) {
    BeforeAll {
        $SourceRoot = Join-Path $Root '..\IAM-Access-Recertification'
        $out = Join-Path $TestDrive 'lab-risk.json'
        # Le résultat précédent porte les dates des niveaux : il est repris comme le ferait le moteur sur place.
        Copy-Item (Join-Path $Root 'docs\accessrisk\identity-risk.json') $out
        & $Engine -OutputPath $out -IdentitiesPath (Join-Path $TestDrive 'lab-id.json') 6> $null
        $produced = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json
        $published = Get-Content (Join-Path $Root 'docs\accessrisk\identity-risk.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    It 'reproduit docs/accessrisk/identity-risk.json' {
        ($produced | ConvertTo-Json -Depth 8 -Compress) | Should -BeExactly ($published | ConvertTo-Json -Depth 8 -Compress)
    }

    It 'la copie chargée par la page porte les mêmes résultats' {
        $line = Get-Content (Join-Path $Root 'docs\accessrisk\identity-risk.js') -Encoding UTF8 | Where-Object { $_ -like 'window.ACCESSRISK = *' }
        $page = ($line -replace '^window\.ACCESSRISK = ', '' -replace ';$', '') | ConvertFrom-Json
        ($page | ConvertTo-Json -Depth 8 -Compress) | Should -BeExactly ($published | ConvertTo-Json -Depth 8 -Compress)
    }

    It 'un second relevé le même jour ajoute un point au lieu d''écraser le premier' {
        $releves = Join-Path $SourceRoot 'releves'
        $first = @(Get-ChildItem $releves -Directory | Where-Object Name -match '^\d{4}-\d{2}-\d{2}$' | Sort-Object Name)[0]
        $folder = Join-Path $TestDrive 'histo'
        foreach ($path in $first.FullName, (Join-Path $releves "$($first.Name)-2")) {
            & $Engine -OutputPath (Join-Path $folder 'r.json') -IdentitiesPath (Join-Path $folder 'id.json') -RelevePath $path 6> $null
        }
        $points = @(Get-Content (Join-Path $folder 'history.json') -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
        @($points.releve) | Should -Be @($first.Name, "$($first.Name)-2")
        @($points.asOf | Select-Object -Unique) | Should -Be @($first.Name)
    }

    It 'un compte orphelin désactivé et sans accès ne pèse plus' {
        $releves = Join-Path $SourceRoot 'releves'
        $last = @(Get-ChildItem $releves -Directory | Sort-Object Name)[-1].FullName
        $folder = Join-Path $TestDrive 'neutre'
        New-Item -ItemType Directory (Join-Path $folder 'releve') | Out-Null
        foreach ($name in 'Audit_ResolveNested.csv', 'Remediation_Verification.csv') {
            (Get-Content (Join-Path $last $name) -Raw -Encoding UTF8) -replace '(; )?Legacy Admin \(legacy-admin\)', '' |
                Set-Content (Join-Path $folder "releve\$name") -Encoding UTF8
        }
        '"SamAccountName","Enabled"', '"legacy-admin","False"' | Set-Content (Join-Path $folder 'releve\Accounts_Inventory.csv') -Encoding UTF8
        & $Engine -OutputPath (Join-Path $folder 'r.json') -IdentitiesPath (Join-Path $folder 'id.json') -RelevePath (Join-Path $folder 'releve') -AsOf $produced.asOf 6> $null
        $legacy = (Get-Content (Join-Path $folder 'r.json') -Raw -Encoding UTF8 | ConvertFrom-Json).identities | Where-Object identityId -eq 'legacy-admin'
        $legacy.level | Should -Be 'LOW'
        $legacy.residualScore | Should -Be 0
        @($legacy.recommendations).Count | Should -Be 0
    }

    It 'l''historique garde un seul point par relevé' {
        & $Engine -OutputPath $out -IdentitiesPath (Join-Path $TestDrive 'lab-id.json') 6> $null
        $points = @(Get-Content (Join-Path $TestDrive 'history.json') -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
        $points.Count | Should -Be 1
        $points[0].asOf | Should -Be $produced.asOf
        $points[0].critical | Should -Be $produced.summary.byLevel.CRITICAL
    }
}
