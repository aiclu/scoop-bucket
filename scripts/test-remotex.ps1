# Offline: exercise the manifest directly without installing Scoop, launching apps or changing user data.
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot '../bucket/remotex.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$install = [scriptblock]::Create($manifest.installer.script -join [Environment]::NewLine)
$bucket = 'aiclu'
$use_cache = $true
$root = Join-Path ([IO.Path]::GetTempPath()) ('remotex-test-' + [guid]::NewGuid().ToString('N'))
$dir = Join-Path $root 'app'
$prior = $env:DOTNET_ROOT_X64
$priorShared = $env:DOTNET_ROOT

function Invoke-ScoopDownload($app, $version, $package, $source, $architecture, $path, $cached, $verify) {
    if ($app -ne 'remotex' -or $version -ne $manifest.version -or $architecture -ne '64bit' -or
        $source -ne 'aiclu' -or $path -ne $dir -or $cached -ne $use_cache -or !$verify) { throw 'Unexpected downloader arguments' }
    if ($package.hash -cnotmatch '^[a-f0-9]{64}$') { throw 'Bad SHA256' }
    $script:requests += $package
    return [IO.Path]::GetFileName($package.url)
}

function Invoke-Extraction($Path, $Name, $Manifest, $ProcessorArchitecture) {
    if ($Path -ne $dir -or $Name -ne [IO.Path]::GetFileName($Manifest.url) -or $ProcessorArchitecture -ne '64bit') {
        throw 'Unexpected extraction request'
    }
    $script:extracted = $true
}

function Assert-Selection($case, [switch]$Small) {
    $script:requests = @()
    $script:extracted = $false
    & $install
    $v = $manifest.version
    $suffix = if ($Small) { '' } else { '-self-contained' }
    $url = "https://github.com/aiclu/RemoteX/releases/download/v$v/RemoteX-$v-net10-x64$suffix.zip"
    if (!$extracted -or $requests.Count -ne 1 -or $requests[0].url -cne $url) { throw "Wrong selection: $case" }
    Write-Host "Passed: $case"
}

function New-TestImage($path, $machine = 0x8664) {
    $bytes = [byte[]]::new(256)
    $bytes[0] = 0x4d
    $bytes[1] = 0x5a
    $bytes[0x3c] = 128
    $bytes[128] = 0x50
    $bytes[129] = 0x45
    [BitConverter]::GetBytes([uint16]$machine).CopyTo($bytes, 132)
    [BitConverter]::GetBytes([uint16]0x20b).CopyTo($bytes, 152)
    [IO.File]::WriteAllBytes($path, $bytes)
}

function New-TestFramework($name, $version, $native) {
    $folder = Join-Path $root "shared\$name\$version"
    New-Item -ItemType Directory -Path $folder | Out-Null
    Set-Content -LiteralPath "$folder\$name.deps.json" -Value '{}'
    New-TestImage "$folder\$native"
    if ($name -eq 'Microsoft.WindowsDesktop.App') {
        foreach ($file in 'PresentationFramework.dll','System.Windows.Forms.dll') { New-TestImage "$folder\$file" }
    }
}

try {
    New-Item -ItemType Directory -Path $dir, "$root\host\fxr\11.0.0", "$root\empty" | Out-Null
    foreach ($file in 'RemoteX.exe','updater.exe') { New-TestImage "$dir\$file" }
    $env:DOTNET_ROOT_X64 = $root
    Assert-Selection 'No shared runtime'
    $largeHash = $requests[0].hash
    New-TestImage "$root\host\fxr\11.0.0\hostfxr.dll"
    foreach ($v in '9.0.9','11.0.0','10.0.11-preview.1') {
        New-TestFramework 'Microsoft.NETCore.App' $v 'coreclr.dll'
        New-TestFramework 'Microsoft.WindowsDesktop.App' $v 'wpfgfx_cor3.dll'
    }
    Assert-Selection 'Other major versions and preview only'
    New-TestFramework 'Microsoft.NETCore.App' '10.0.9' 'coreclr.dll'
    Assert-Selection 'Core only'
    New-TestFramework 'Microsoft.WindowsDesktop.App' '10.0.10' 'wpfgfx_cor3.dll'
    Assert-Selection 'Core patch too old'
    New-TestFramework 'Microsoft.NETCore.App' '10.0.11' 'coreclr.dll'
    Assert-Selection 'Compatible desktop and newer core patch' -Small
    if ($largeHash -eq $requests[0].hash) { throw 'The two packages require distinct digests' }
    $env:DOTNET_ROOT = $root
    $env:DOTNET_ROOT_X64 = "$root\empty"
    Assert-Selection 'Architecture-specific override takes priority'
    $env:DOTNET_ROOT_X64 = $null
    $use_cache = $false
    Assert-Selection 'Shared override, no cache' -Small
    $dll = "$root\shared\Microsoft.WindowsDesktop.App\10.0.10\wpfgfx_cor3.dll"
    New-TestImage $dll 0x14c
    Assert-Selection 'x86 desktop'
    New-TestImage $dll 0xaa64
    Assert-Selection 'ARM64 desktop'
    [IO.File]::WriteAllBytes($dll, [byte[]]@(0x4d, 0x5a))
    Assert-Selection 'Truncated PE'
} finally {
    $env:DOTNET_ROOT_X64 = $prior
    $env:DOTNET_ROOT = $priorShared
    if ((Test-Path -LiteralPath $root) -and (Resolve-Path -LiteralPath $root).Path -eq $root -and
        (Split-Path $root -Leaf) -match '^remotex-test-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
