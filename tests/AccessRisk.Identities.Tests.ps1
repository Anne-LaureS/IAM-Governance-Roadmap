# AccessRisk, rapprochement des identités (accessrisk/Normalize-Identities.ps1) :
#  1. chaque règle, sur un jeu expérimental qui réunit les cas difficiles (homonymes, comptes d'administration,
#     « Nom (login) », compte inconnu, comptes non humains) ;
#  2. le fichier versionné accessrisk/data/identities.json est reproduit à partir des dépôts voisins.

BeforeDiscovery {
    $parent = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $missing = @('IAM-Access-Recertification', 'IAM-JIT-PAM' | Where-Object { -not (Test-Path (Join-Path $parent $_)) })
}

BeforeAll {
    $Root = Split-Path $PSScriptRoot -Parent
    $Script = Join-Path $Root 'accessrisk\Normalize-Identities.ps1'

    function New-Fixture([string]$Folder) {
        New-Item -ItemType Directory -Path "$Folder\sample-data", "$Folder\pam" -Force | Out-Null
        @'
SamAccountName,Name,Status,Type,Owner,Department,LeaveDate
jmasson,Julie Masson,Active,Employee,,Compta,
pdurand,Paul Durand,Active,Employee,,IT,
adm-pdurand,Paul Durand (adm-pdurand),Active,Admin,Paul Durand,,
adm-nroy,Nina Roy (adm-nroy),Active,Admin,Nina Roy,,
amartin,Alex Martin,Active,Employee,,RH,
amartin2,Alex Martin,Active,Employee,,Paie,
adm-orph,Compte sans propriétaire,Active,Admin,,,
svc-app,Service App (svc-app),Active,Service,IT,,
'@ | Set-Content "$Folder\sample-data\HR_Referential.csv" -Encoding UTF8
        @'
SamAccountName,Name
legacy,Legacy Admin (legacy)
'@ | Set-Content "$Folder\sample-data\Accounts_Inventory.csv" -Encoding UTF8
        @'
Person
JMASSON
Julie Masson
Julie Masson (jmasson)
Paul Durand (adm-pdurand)
Nina Roy
Alex Martin
Julie Masson (consultante)
Marc Petit (consultante)
Legacy Admin (legacy)
Service App (svc-app)
'@ | Set-Content "$Folder\CertificationCampaign.csv" -Encoding UTF8
    }
}

Describe 'Règles de rapprochement (jeu expérimental)' {
    BeforeAll {
        $fixture = Join-Path $TestDrive 'src'
        New-Fixture $fixture
        $out = Join-Path $TestDrive 'identities.json'
        & $Script -SourcePath $fixture -PamPath "$fixture\pam" -OutputPath $out 3> $null 6> $null
        $result = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json
        $byId = @{}
        foreach ($i in $result.identities) { $byId[$i.identityId] = $i }
    }

    It 'le login, le nom et « Nom (login) » désignent la même personne, sans tenir compte de la casse' {
        @($result.identities | Where-Object { $_.displayName -eq 'Julie Masson' -and $_.matching -eq 'referentiel' }).Count | Should -Be 1
        $byId['jmasson'].accounts | Should -Be @('jmasson')
        $byId['jmasson'].aliases.Count | Should -BeGreaterOrEqual 2
    }

    It 'rattache un compte d''administration au compte nominatif de son propriétaire' {
        $byId['pdurand'].accounts | Should -Be @('adm-pdurand', 'pdurand')
        $byId.ContainsKey('adm-pdurand') | Should -BeFalse
    }

    It 'un propriétaire sans compte nominatif reste une personne identifiée' {
        $byId['adm-nroy'].displayName | Should -Be 'Nina Roy'
        $byId['adm-nroy'].identityType | Should -Be 'Employee'
        $byId['adm-nroy'].matching | Should -Be 'referentiel'
        @($result.identities | Where-Object displayName -eq 'Nina Roy').Count | Should -Be 1
    }

    It 'ne choisit pas entre deux homonymes' {
        $byId['amartin'].sources | Should -BeNullOrEmpty
        $byId['amartin2'].sources | Should -BeNullOrEmpty
        $byId['Alex Martin'].matching | Should -Be 'a_revoir'
    }

    It 'ne fusionne pas sur la ressemblance d''un nom' {
        $byId['Julie Masson (consultante)'].matching | Should -Be 'a_revoir'
        $byId['Marc Petit (consultante)'].matching | Should -Be 'a_revoir'
    }

    It 'met « à revoir » un compte absent du référentiel, avec son login pour clé' {
        $byId['legacy'].matching | Should -Be 'a_revoir'
        $byId['legacy'].identityType | Should -Be 'Unknown'
        $byId['legacy'].displayName | Should -Be 'Legacy Admin'
    }

    It 'un compte d''administration sans propriétaire est à revoir' {
        $byId['adm-orph'].matching | Should -Be 'a_revoir'
    }

    It 'écarte les comptes non humains et les liste à part' {
        $byId.ContainsKey('svc-app') | Should -BeFalse
        $result.excluded.account | Should -Be @('svc-app')
    }

    It 'ne perd aucun compte et n''en compte aucun deux fois' {
        $accounts = @($result.identities | ForEach-Object { $_.accounts })
        @($accounts | Group-Object | Where-Object Count -gt 1) | Should -BeNullOrEmpty
        foreach ($expected in 'jmasson', 'pdurand', 'adm-pdurand', 'adm-nroy', 'amartin', 'amartin2', 'adm-orph', 'legacy') {
            $accounts | Should -Contain $expected
        }
    }
}

Describe 'Identités du lab' -Skip:($missing.Count -gt 0) {
    BeforeAll {
        $out = Join-Path $TestDrive 'lab.json'
        & $Script -OutputPath $out 6> $null
        $produced = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json
        $published = Get-Content (Join-Path $Root 'accessrisk\data\identities.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    It 'reproduit accessrisk/data/identities.json' {
        ($produced | ConvertTo-Json -Depth 6 -Compress) | Should -BeExactly ($published | ConvertTo-Json -Depth 6 -Compress)
    }

    It 'chaque personne de la campagne, hors comptes de service, a une seule identité' {
        $campaign = Import-Csv (Join-Path $Root '..\IAM-Access-Recertification\CertificationCampaign.csv') -Encoding UTF8
        foreach ($name in ($campaign.Person | Sort-Object -Unique | Where-Object { $_ -notmatch '\(svc-' })) {
            @($produced.identities | Where-Object { $_.aliases -ccontains $name }).Count | Should -Be 1 -Because $name
        }
    }
}
