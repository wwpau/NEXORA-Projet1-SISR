
Import-Module ActiveDirectory

$csv = "C:\NEXORA\users_marseille.csv"
$domain = "DC=mrs-nexora,DC=local"
$log = "C:\NEXORA\import.log"

# Mode simulation : aucune modification AD
$simulation = $true

$users = Import-Csv -Path $csv -Delimiter ";" -Encoding UTF8

foreach ($u in $users) {
    try {
        $prenom = $u.Prenom.Trim()
        $nom = $u.Nom.Trim()
        $email = $u.Email.Trim()
        $ou = $u.OU.Trim()
        $groupe = $u.Groupe.Trim()
        $login = $email.Split("@")[0]

        if (!$prenom -or !$nom -or !$email -or !$ou -or !$groupe) {
            throw "Champ obligatoire manquant"
        }

        if ($email -notmatch '^[^@\s]+@mrs-nexora\.local$') {
            throw "Adresse incorrecte : $email"
        }

        $ouPath = "OU=$ou,$domain"

        if (!(Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouPath'")) {
            throw "OU inexistante : $ou"
        }

        if (!(Get-ADGroup -Filter "SamAccountName -eq '$groupe'")) {
            throw "Groupe inexistant : $groupe"
        }

        if (Get-ADUser -Filter "SamAccountName -eq '$login'") {
            throw "Utilisateur deja existant : $login"
        }

        if ($simulation) {
            Write-Host "[SIMULATION] $prenom $nom -> $ou / $groupe" -ForegroundColor Cyan
        }
        else {
            $password = Read-Host "Mot de passe initial pour $login" -AsSecureString

            New-ADUser -Name "$prenom $nom" `
                -GivenName $prenom `
                -Surname $nom `
                -SamAccountName $login `
                -UserPrincipalName $email `
                -EmailAddress $email `
                -Path $ouPath `
                -AccountPassword $password `
                -Enabled $true `
                -ChangePasswordAtLogon $true

            Add-ADGroupMember -Identity $groupe -Members $login
            Write-Host "[OK] $login" -ForegroundColor Green
        }
    }
    catch {
        $message = "[ERREUR] $($u.Email) : $_"
        Write-Warning $message
        Add-Content -Path $log -Value $message
    }
}
