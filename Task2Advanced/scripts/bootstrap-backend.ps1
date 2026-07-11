param(
    [string]$ServiceAccountName = "tf-state-sa",
    [string]$BucketName
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Invoke-YcJson {
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments
    )

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"

    try {
        # JSON читаем только из stdout.
        # Служебный прогресс yc из stderr не объединяем с результатом.
        $result = & yc @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }

    if ($exitCode -ne 0) {
        throw "yc command failed with exit code ${exitCode}: yc $($Arguments -join ' ')"
    }


    $json = (($result | ForEach-Object { "$_" }) -join "`n").Trim()

    if ([string]::IsNullOrWhiteSpace($json) -or $json -eq "[]") {
        return $null
    }

    try {
        return ConvertFrom-Json -InputObject $json
    }
    catch {
        throw "yc returned invalid JSON for command: yc $($Arguments -join ' ')"
    }
}

$folderId = (yc config get folder-id).Trim()

if ([string]::IsNullOrWhiteSpace($folderId)) {
    throw "Yandex Cloud folder-id is not configured. Run 'yc init'."
}

if ([string]::IsNullOrWhiteSpace($BucketName)) {
    $suffix = $folderId.Substring(
        [Math]::Max(0, $folderId.Length - 10)
    )

    # Имя bucket должно быть глобально уникальным.
    $BucketName = "future-2-0-tfstate-$suffix"
}

Write-Host "Folder ID: $folderId"
Write-Host "Bucket:    $BucketName"

# Создаём отдельный service account для Terraform backend.
$serviceAccount = $null

# Пытаемся получить существующий service account напрямую по имени.
$existingServiceAccountJson = & yc iam service-account get `
    --name $ServiceAccountName `
    --folder-id $folderId `
    --format json `
    --no-user-output 2>$null

$getServiceAccountExitCode = $LASTEXITCODE

if ($getServiceAccountExitCode -eq 0 -and
    -not [string]::IsNullOrWhiteSpace(($existingServiceAccountJson -join "`n"))) {

    $serviceAccount = ConvertFrom-Json `
        -InputObject (($existingServiceAccountJson -join "`n").Trim())

    Write-Host "Using existing service account '$ServiceAccountName'."
}
else {
    Write-Host "Creating service account '$ServiceAccountName'..."

    $serviceAccount = Invoke-YcJson -Arguments @(
        "iam", "service-account", "create",
        "--name", $ServiceAccountName,
        "--description", "Terraform remote state access",
        "--folder-id", $folderId,
        "--format", "json",
        "--no-user-output"
    )
}

if ($null -eq $serviceAccount -or
    [string]::IsNullOrWhiteSpace($serviceAccount.id)) {
    throw "Failed to resolve service account '$ServiceAccountName'."
}

Write-Host "Service account ID: $($serviceAccount.id)"

# Backend должен читать, записывать и удалять lock-файл.
& yc resource-manager folder add-access-binding `
    --id $folderId `
    --role storage.editor `
    --service-account-id $serviceAccount.id

if ($LASTEXITCODE -ne 0) {
    throw "Failed to assign storage.editor role."
}

# Создаём приватный bucket, если его ещё нет.
$buckets = @(
    Invoke-YcJson -Arguments @(
        "storage", "bucket", "list",
        "--folder-id", $folderId,
        "--format", "json"
    )
)

$bucket = @($buckets) |
    Where-Object {
        $null -ne $_ -and
        $_.PSObject.Properties.Name -contains "name" -and
        $_.name -eq $BucketName
    } |
    Select-Object -First 1

$bucketExists = $null -ne $bucket

if (-not $bucketExists) {
    Write-Host "Creating private bucket '$BucketName'..."

    & yc storage bucket create `
        --name $BucketName `
        --folder-id $folderId

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to create bucket. The name may already be used globally."
    }
}

# Versioning позволяет восстанавливать предыдущие версии state.
& yc storage bucket update `
    --name $BucketName `
    --versioning versioning-enabled `
    --folder-id $folderId

if ($LASTEXITCODE -ne 0) {
    throw "Failed to enable bucket versioning."
}

# Секрет статического ключа выдаётся только один раз.
$key = Invoke-YcJson -Arguments @(
    "iam", "access-key", "create",
    "--service-account-id", $serviceAccount.id,
    "--description", "Terraform S3 backend",
    "--format", "json"
)

$env:AWS_ACCESS_KEY_ID     = $key.access_key.key_id
$env:AWS_SECRET_ACCESS_KEY = $key.secret
$env:TF_STATE_BUCKET       = $BucketName

Write-Host ""
Write-Host "Backend created successfully."
Write-Host ""
Write-Host "TF_STATE_BUCKET=$BucketName"
Write-Host "AWS_ACCESS_KEY_ID=$($key.access_key.key_id)"
Write-Host "AWS_SECRET_ACCESS_KEY=$($key.secret)"
Write-Host ""
Write-Warning "Save the secret now. Yandex Cloud will not show it again."
Write-Warning "Do not commit these values to Git."