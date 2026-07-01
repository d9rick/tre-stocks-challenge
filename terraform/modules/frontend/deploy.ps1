param(
    [Parameter(Mandatory = $true)][string]$FrontendDir,
    [Parameter(Mandatory = $true)][string]$BucketName,
    [Parameter(Mandatory = $true)][string]$DistributionId,
    [Parameter(Mandatory = $true)][string]$ApiUrl,
    [string]$AwsProfile = "",
    [string]$Region = "us-east-2"
)

$ErrorActionPreference = "Stop"

# PowerShell's -ErrorActionPreference does NOT trip on a native exe's non-zero
# exit code, so check $LASTEXITCODE explicitly -- otherwise a failed build would
# silently ship a stale dist/ to S3.
function Assert-LastExit {
    param([string]$What)
    if ($LASTEXITCODE -ne 0) {
        throw "$What failed with exit code $LASTEXITCODE"
    }
}

# aws CLI calls get a --profile flag only when one was supplied (CI uses none).
$profileArgs = @()
if ($AwsProfile -ne "") {
    $profileArgs = @("--profile", $AwsProfile)
}

Push-Location $FrontendDir
try {
    # `npm install` (not `npm ci`) locally: ci wipes node_modules first, which
    # fails with EPERM when a running Vite/esbuild process holds esbuild.exe.
    # install is idempotent and leaves locked-but-current files alone. CI runs
    # on a clean runner and uses `npm ci` there.
    Write-Host "Installing dependencies..."
    npm install
    Assert-LastExit "npm install"

    Write-Host "Building frontend (VITE_API_URL=$ApiUrl)..."
    $env:VITE_API_URL = $ApiUrl
    npm run build
    Assert-LastExit "npm run build"

    Write-Host "Syncing dist/ to s3://$BucketName ..."
    aws s3 sync "dist" "s3://$BucketName" --delete --region $Region $profileArgs
    Assert-LastExit "aws s3 sync"

    Write-Host "Invalidating CloudFront distribution $DistributionId ..."
    aws cloudfront create-invalidation --distribution-id $DistributionId --paths "/*" $profileArgs | Out-Null
    Assert-LastExit "aws cloudfront create-invalidation"

    Write-Host "Frontend deployed."
}
finally {
    Pop-Location
}
