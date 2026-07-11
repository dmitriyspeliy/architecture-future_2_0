param(
    [string]$ServiceAccountName = "tf-ci-sa",
    [string]$FederationName = "github-actions-terraform",
    [string]$GitHubOwner,
    [string]$GitHubRepository
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Invoke-YcJson {
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments
    )

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"

    try {
        $result = & yc @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    if ($exitCode -ne 0) {
        throw "yc command failed with exit code ${exitCode}: yc $($Arguments -join ' ')"
    }

    $json = (($result | ForEach-Object { "$_" }) -join "`n").Trim()

    if ([string]::IsNullOrWhiteSpace($json) -or $json -eq "[]") {
        return $null
    }

    return ConvertFrom-Json -InputObject $json
}

function Get-YcJsonOrNull {
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments
    )

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"

    try {
        $result = & yc @Arguments 2>$null
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    if ($exitCode -ne 0) {
        return $null
    }

    $json = (($result | ForEach-Object { "$_" }) -join "`n").Trim()

    if ([string]::IsNullOrWhiteSpace($json) -or $json -eq "[]") {
        return $null
    }

    return ConvertFrom-Json -InputObject $json
}

$folderId = (yc config get folder-id).Trim()

if ([string]::IsNullOrWhiteSpace($folderId)) {
    throw "Yandex Cloud folder-id is not configured. Run 'yc init'."
}

# Определяем owner/repository из git remote origin.
if ([string]::IsNullOrWhiteSpace($GitHubOwner) -or
    [string]::IsNullOrWhiteSpace($GitHubRepository)) {

    $originUrl = (git remote get-url origin).Trim()

    $patterns = @(
        '^https://github\.com/(?<owner>[^/]+)/(?<repo>[^/]+?)(?:\.git)?$',
        '^git@github\.com:(?<owner>[^/]+)/(?<repo>[^/]+?)(?:\.git)?$'
    )

    $match = $null

    foreach ($pattern in $patterns) {
        if ($originUrl -match $pattern) {
            $match = $Matches
            break
        }
    }

    if ($null -eq $match) {
        throw "Cannot parse GitHub repository from origin URL: $originUrl"
    }

    $GitHubOwner = $match.owner
    $GitHubRepository = $match.repo
}

Write-Host "Folder ID:        $folderId"
Write-Host "GitHub repository: $GitHubOwner/$GitHubRepository"

# Создание или получение service account.
$serviceAccount = Get-YcJsonOrNull -Arguments @(
    "iam", "service-account", "get",
    "--name", $ServiceAccountName,
    "--folder-id", $folderId,
    "--format", "json",
    "--no-user-output"
)

if ($null -eq $serviceAccount) {
    Write-Host "Creating service account '$ServiceAccountName'..."

    $serviceAccount = Invoke-YcJson -Arguments @(
        "iam", "service-account", "create",
        "--name", $ServiceAccountName,
        "--description", "Terraform CI/CD service account",
        "--folder-id", $folderId,
        "--format", "json",
        "--no-user-output"
    )
}
else {
    Write-Host "Using existing service account '$ServiceAccountName'."
}

$serviceAccountId = $serviceAccount.id

Write-Host "Service account ID: $serviceAccountId"

# Минимальные роли для текущего Terraform-модуля.
$roles = @(
    "compute.editor",
    "vpc.user",
    "vpc.publicAdmin"
)

foreach ($role in $roles) {
    Write-Host "Assigning role: $role"

    & yc resource-manager folder add-access-binding `
        --id $folderId `
        --role $role `
        --service-account-id $serviceAccountId `
        --no-user-output

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to assign role '$role'."
    }
}

$audience = "https://github.com/$GitHubOwner"

# Создание или получение OIDC-федерации.
$federation = Get-YcJsonOrNull -Arguments @(
    "iam", "workload-identity", "oidc", "federation", "get",
    "--name", $FederationName,
    "--folder-id", $folderId,
    "--format", "json",
    "--no-user-output"
)

if ($null -eq $federation) {
    Write-Host "Creating workload identity federation '$FederationName'..."

    $federation = Invoke-YcJson -Arguments @(
        "iam", "workload-identity", "oidc", "federation", "create",
        "--name", $FederationName,
        "--description", "GitHub Actions federation for Terraform",
        "--issuer", "https://token.actions.githubusercontent.com",
        "--audiences", $audience,
        "--jwks-url",
        "https://token.actions.githubusercontent.com/.well-known/jwks",
        "--folder-id", $folderId,
        "--format", "json",
        "--no-user-output"
    )
}
else {
    Write-Host "Using existing federation '$FederationName'."
}

$federationId = $federation.id

Write-Host "Federation ID: $federationId"
Write-Host "Audience:      $audience"

# Разрешаем запуск plan из Pull Request и apply через environments.
$subjects = @(
    "repo:$GitHubOwner/$GitHubRepository`:pull_request",
    "repo:$GitHubOwner/$GitHubRepository`:environment:dev",
    "repo:$GitHubOwner/$GitHubRepository`:environment:stage",
    "repo:$GitHubOwner/$GitHubRepository`:environment:prod"
)

$existingCredentials = @(
    Invoke-YcJson -Arguments @(
        "iam", "workload-identity", "federated-credential", "list",
        "--service-account-id", $serviceAccountId,
        "--format", "json",
        "--no-user-output"
    )
)

foreach ($subject in $subjects) {
    $exists = @($existingCredentials) |
        Where-Object {
            $null -ne $_ -and
            $_.PSObject.Properties.Name -contains "external_subject_id" -and
            $_.external_subject_id -eq $subject
        } |
        Select-Object -First 1

    if ($null -ne $exists) {
        Write-Host "Federated credential already exists: $subject"
        continue
    }

    Write-Host "Creating federated credential: $subject"

    Invoke-YcJson -Arguments @(
        "iam", "workload-identity", "federated-credential", "create",
        "--service-account-id", $serviceAccountId,
        "--federation-id", $federationId,
        "--external-subject-id", $subject,
        "--format", "json",
        "--no-user-output"
    ) | Out-Null
}

Write-Host ""
Write-Host "CI identity configured successfully."
Write-Host ""
Write-Host "YC_SERVICE_ACCOUNT_ID=$serviceAccountId"
Write-Host "YC_FOLDER_ID=$folderId"
Write-Host "OIDC_AUDIENCE=$audience"