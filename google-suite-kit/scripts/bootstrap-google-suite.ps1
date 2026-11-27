<#
.SYNOPSIS
  Google 全家桶环境盘点与一键部署脚本 (Windows PowerShell)
.EXAMPLE
  .\bootstrap-google-suite.ps1 -CheckOnly
  .\bootstrap-google-suite.ps1 -InstallGws -InstallColab -InstallChromeMcp -ChromeMode zeroPopup -CreateZeroPopupShortcut
#>
param(
    [switch]$CheckOnly,
    [switch]$InstallGws,
    [switch]$InstallGwscli,
    [switch]$InstallColab,
    [switch]$InstallChromeMcp,
    [ValidateSet("autoConnect", "zeroPopup")]
    [string]$ChromeMode = "autoConnect",
    [string]$DedicatedProfileDir = "$HOME\.chrome-agent-profile",
    [switch]$CreateZeroPopupShortcut,
    [switch]$ForceReinstall,
    [string]$EnableWorkspaceApisProject = ""
)

$ErrorActionPreference = "Stop"

function Find-ExePath {
    param([string[]]$Candidates, [string]$CommandName)
    $cmd = Get-Command $CommandName -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($c in $Candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    return $null
}

$nodeExe   = Find-ExePath @("C:\Program Files\nodejs\node.exe", "$env:LOCALAPPDATA\Programs\nodejs\node.exe") "node"
$npmCmd    = Find-ExePath @("C:\Program Files\nodejs\npm.cmd") "npm"
$uvExe     = Find-ExePath @("$HOME\.local\bin\uv.exe", "$env:USERPROFILE\.cargo\bin\uv.exe") "uv"
$gcloudCmd = Find-ExePath @("$HOME\.dsh\tools\google-cloud-sdk\bin\gcloud.cmd", "$env:LOCALAPPDATA\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd") "gcloud"
$gwsCmd    = Find-ExePath @("$env:APPDATA\npm\gws.cmd") "gws"
$gwscliExe = Find-ExePath @("$HOME\.dsh\tools\gwscli\bin\gwscli.exe", "$HOME\bin\gwscli.exe") "gwscli"
$colabExe  = Find-ExePath @("$HOME\.local\bin\colab.exe") "colab"

$cdmEntry = Join-Path $env:APPDATA "npm\node_modules\chrome-devtools-mcp\out\Default\gen\src\bin\chrome-devtools-mcp.js"
$mcpConfigPath = Join-Path $HOME ".gemini\config\mcp_config.json"
$gwsSecretPath = Join-Path $HOME ".config\gws\client_secret.json"
$gwsCredPath   = Join-Path $HOME ".config\gws\credentials.enc"
$activePort    = Join-Path $env:LOCALAPPDATA "Google\Chrome\User Data\DevToolsActivePort"

$status = [ordered]@{
    node               = $nodeExe
    npm                = $npmCmd
    uv                 = $uvExe
    gcloud             = $gcloudCmd
    gws                = $gwsCmd
    gws_client_secret  = (Test-Path $gwsSecretPath)
    gws_encrypted_auth = (Test-Path $gwsCredPath)
    gwscli             = $gwscliExe
    colab              = $colabExe
    chrome_mcp_entry   = if (Test-Path $cdmEntry) { $cdmEntry } else { $null }
    mcp_config_exists  = (Test-Path $mcpConfigPath)
    chrome_9222_active = (Test-Path $activePort)
}

Write-Output "=== Google Suite Environment Audit ==="
$status | ConvertTo-Json -Depth 4

if ($CheckOnly) {
    exit 0
}

if ($InstallGws) {
    if (-not $npmCmd) { throw "npm not found. Please install Node.js 18+ first." }
    Write-Output "Installing @googleworkspace/cli (gws)..."
    & $npmCmd install -g @googleworkspace/cli
    New-Item -ItemType Directory -Force -Path (Join-Path $HOME ".config\gws") | Out-Null
}

if ($InstallGwscli) {
    Write-Output "Installing official gwscli..."
    Invoke-Expression ((New-Object Net.WebClient).DownloadString('https://dl.google.com/workspace-cli/install.ps1'))
}

if ($InstallColab) {
    if (-not $uvExe) { throw "uv not found. Install uv first: irm https://astral.sh/uv/install.ps1 | iex" }
    Write-Output "Installing google-colab-cli..."
    & $uvExe tool install google-colab-cli
}

if ($InstallChromeMcp) {
    if (-not $npmCmd -or -not $nodeExe) { throw "Node.js / npm not found." }
    if ($ForceReinstall -or -not (Test-Path $cdmEntry)) {
        Write-Output "Installing chrome-devtools-mcp..."
        & $npmCmd install -g chrome-devtools-mcp@latest
    }
    if (-not (Test-Path $cdmEntry)) {
        $pkgDir = Join-Path $env:APPDATA "npm\node_modules\chrome-devtools-mcp"
        $pkg = Get-Content (Join-Path $pkgDir "package.json") -Raw | ConvertFrom-Json
        $binRel = if ($pkg.bin -is [string]) { $pkg.bin } else { $pkg.bin.'chrome-devtools-mcp' }
        $cdmEntry = [System.IO.Path]::GetFullPath((Join-Path $pkgDir $binRel))
    }

    $mcpDir = Split-Path $mcpConfigPath -Parent
    New-Item -ItemType Directory -Force -Path $mcpDir | Out-Null
    $cfg = if (Test-Path $mcpConfigPath) {
        Get-Content $mcpConfigPath -Raw | ConvertFrom-Json
    } else {
        [PSCustomObject]@{ mcpServers = [PSCustomObject]@{} }
    }
    if (-not $cfg.mcpServers) {
        $cfg | Add-Member -NotePropertyName "mcpServers" -NotePropertyValue ([PSCustomObject]@{}) -Force
    }

    $modeArg = if ($ChromeMode -eq "zeroPopup") { "--browserUrl=http://127.0.0.1:9223" } else { "--autoConnect" }
    $chromeObj = [PSCustomObject]@{
        command = $nodeExe
        args    = @($cdmEntry, $modeArg)
    }
    $cfg.mcpServers | Add-Member -NotePropertyName "chrome_devtools" -NotePropertyValue $chromeObj -Force
    $cfg | ConvertTo-Json -Depth 10 | Set-Content -Path $mcpConfigPath -Encoding UTF8
    Write-Output "Registered chrome_devtools ($modeArg) in $mcpConfigPath"
}

if ($CreateZeroPopupShortcut) {
    $chromeExe = "C:\Program Files\Google\Chrome\Application\chrome.exe"
    if (-not (Test-Path $chromeExe)) { throw "Chrome not found at $chromeExe" }
    New-Item -ItemType Directory -Force -Path $DedicatedProfileDir | Out-Null
    $desktop = [Environment]::GetFolderPath("Desktop")
    $lnkPath = Join-Path $desktop "Chrome (AI Zero-Popup).lnk"
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnkPath)
    $sc.TargetPath = $chromeExe
    $sc.Arguments = "--remote-debugging-port=9223 --user-data-dir=`"$DedicatedProfileDir`" --no-first-run --no-default-browser-check"
    $sc.Save()
    Write-Output "Created Desktop shortcut: $lnkPath"
}

if ($EnableWorkspaceApisProject) {
    if (-not $gcloudCmd) { throw "gcloud CLI not found." }
    Write-Output "Enabling 12 core Google Workspace APIs on project $EnableWorkspaceApisProject..."
    & $gcloudCmd services enable `
        drive.googleapis.com gmail.googleapis.com docs.googleapis.com `
        sheets.googleapis.com slides.googleapis.com calendar-json.googleapis.com `
        tasks.googleapis.com people.googleapis.com forms.googleapis.com `
        script.googleapis.com meet.googleapis.com classroom.googleapis.com `
        --project=$EnableWorkspaceApisProject --quiet
}
