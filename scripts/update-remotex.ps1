# Run with PowerShell 7. Only the manifest is written. Git operations belong to CI.
[CmdletBinding()]
param([switch]$Verify)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$path = Join-Path $PSScriptRoot '../bucket/remotex.json'
$manifest = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
$headers = @{ Accept = 'application/vnd.github+json' }
if ($env:GH_TOKEN) { $headers.Authorization = "Bearer $env:GH_TOKEN" }
$release = Invoke-RestMethod -Uri 'https://api.github.com/repos/aiclu/RemoteX/releases/latest' -Headers $headers
if ($release.draft -or $release.prerelease -or $release.tag_name -cnotmatch '^v(\d+\.\d+\.\d+)$') {
    throw 'Expected a stable RemoteX release tag.'
}
$version = $Matches[1]
if ([version]$version -lt [version]$manifest.version) { throw 'Refusing to downgrade.' }
if ($version -eq $manifest.version -and !$Verify) { return }

function Get-PackageHash([string]$Suffix) {
    $name = "RemoteX-$version-net10-x64$Suffix.zip"
    $url = "https://github.com/aiclu/RemoteX/releases/download/v$version/$name"
    $assets = @($release.assets | Where-Object { $_.name -ceq $name -and $_.state -eq 'uploaded' })
    if ($assets.Count -ne 1 -or $assets[0].browser_download_url -cne $url) {
        throw "Release asset missing or unexpected: $name"
    }
    $temp = [IO.Path]::GetTempFileName()
    try {
        Invoke-WebRequest -Uri $url -OutFile $temp -TimeoutSec 480
        $hash = (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($assets[0].digest -ne "sha256:$hash") { throw "Release digest mismatch: $name" }
        $zip = [IO.Compression.ZipFile]::OpenRead($temp)
        try {
            # The single-file build bundles native libraries inside RemoteX.exe.
            foreach ($exe in 'RemoteX.exe', 'updater.exe') {
                if ($zip.GetEntry($exe).Length -le 0) { throw "Missing $exe in $name" }
            }
        } finally { $zip.Dispose() }
    } finally { Remove-Item -LiteralPath $temp -Force }
    Write-Host "Verified $name ($hash)"
    return $hash
}

# Keep the pinned LICENSE hash. A license change requires manual review.
$license = $manifest.architecture.'64bit'
$licenseUrl = "https://raw.githubusercontent.com/aiclu/RemoteX/v$version/LICENSE"
$temp = [IO.Path]::GetTempFileName()
try {
    Invoke-WebRequest -Uri $licenseUrl -OutFile $temp -TimeoutSec 60
    if ((Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $license.hash) {
        throw 'RemoteX LICENSE changed. Review the license before updating the manifest.'
    }
} finally { Remove-Item -LiteralPath $temp -Force }

# The installer is embedded so pinned versions work without a checkout of the bucket.
$scriptLines = $manifest.installer.script
foreach ($key in 'frameworkHash', 'selfContainedHash') {
    $suffix = if ($key -eq 'frameworkHash') { '' } else { '-self-contained' }
    $hash = Get-PackageHash $suffix
    $prefix = '$' + $key + ' = '
    $current = @($scriptLines | Where-Object { $_.StartsWith($prefix) })
    if ($current.Count -ne 1 -or $current[0] -cnotmatch " = '[a-f0-9]{64}'$") { throw "Invalid manifest field: $key" }
    $expected = "$prefix'$hash'"
    if ($Verify -and $current[0] -cne $expected) { throw "Manifest digest mismatch: $key" }
    $scriptLines[[array]::IndexOf($scriptLines, $current[0])] = $expected
}
if ($Verify) {
    if ($manifest.version -ne $version -or $license.url -cne $licenseUrl) {
        throw 'Manifest does not match the latest stable release.'
    }
    return
}
$manifest.version = $version
$license.url = $licenseUrl
$manifest | ConvertTo-Json -Depth 16 | Set-Content -LiteralPath $path -Encoding utf8NoBOM
