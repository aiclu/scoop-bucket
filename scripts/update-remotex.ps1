# Run with PowerShell 7. Only the manifest is written. Git operations belong to CI.
[CmdletBinding()]
param([switch]$Verify)

$ErrorActionPreference = 'Stop'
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

$name = "RemoteX-$version-net10-x64-self-contained.zip"
$url = "https://github.com/aiclu/RemoteX/releases/download/v$version/$name"
$assets = @($release.assets | Where-Object { $_.name -ceq $name -and $_.state -eq 'uploaded' })
if ($assets.Count -ne 1 -or $assets[0].browser_download_url -cne $url) {
    throw "Release asset missing or unexpected: $name"
}
$temp = [IO.Path]::GetTempFileName()
try {
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $url -OutFile $temp -TimeoutSec 480
    $hash = (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($assets[0].digest -ne "sha256:$hash") { throw 'Release digest mismatch.' }
    $zip = [IO.Compression.ZipFile]::OpenRead($temp)
    try {
        # The single-file build bundles native libraries inside RemoteX.exe.
        if ($zip.GetEntry('RemoteX.exe').Length -le 0) { throw "Missing RemoteX.exe in $name" }
    } finally { $zip.Dispose() }
} finally { Remove-Item -LiteralPath $temp -Force }

$package = $manifest.architecture.'64bit'
if ($version -eq $manifest.version -or $Verify) {
    if ($manifest.version -ne $version -or $package.url -cne $url -or $package.hash -ne $hash) {
        throw 'Manifest does not match the latest stable package.'
    }
    Write-Host "Verified $name ($hash)"
    return
}
$manifest.version = $version
$package.url = $url
$package.hash = $hash
$manifest | ConvertTo-Json -Depth 16 | Set-Content -LiteralPath $path -Encoding utf8NoBOM
