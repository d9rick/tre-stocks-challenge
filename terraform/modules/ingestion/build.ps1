param(
    [Parameter(Mandatory = $true)][string]$SourceDir,
    [Parameter(Mandatory = $true)][string]$BuildDir
)

$ErrorActionPreference = "Stop"

# start from a clean build directory
if (Test-Path $BuildDir) {
    Remove-Item -Recurse -Force $BuildDir
}
New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

# copy over scripts
Copy-Item (Join-Path $SourceDir "handler.py") $BuildDir
Copy-Item (Join-Path $SourceDir "mover.py") $BuildDir

# install requests for the lambda
python -m pip install requests --target $BuildDir --quiet --no-compile

Write-Host "Built Lambda package in $BuildDir"
