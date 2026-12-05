<#
.SYNOPSIS
    Copies Alta Beacon skills into the user skills folder of agent tools that read
    Agent Skills directly (Codex: ~/.agents/skills).

.DESCRIPTION
    Claude Code installs these skills as plugins from the marketplace and doesn't need
    this script. Other agent tools that follow the open Agent Skills format look for
    <skills folder>\<skill name>\SKILL.md. This script copies each skill folder from
    plugins\<plugin>\skills\ in this repo into that folder.

    It is safe to run again (for example after git pull): it refreshes the folders it
    created and removes those whose skill no longer exists here. It never touches a
    folder it didn't create. The folders it owns are listed in
    <skills folder>\.cloud-beacon-skills.json.

.PARAMETER Plugins
    Plugins whose skills to install. Defaults to the D365 development set.

.PARAMETER Destination
    The skills folder. Defaults to $HOME\.agents\skills (Codex user scope).

.PARAMETER Remove
    Delete every skill folder this script installed, and its manifest.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\Sync-AgentSkills.ps1
    powershell -ExecutionPolicy Bypass -File scripts\Sync-AgentSkills.ps1 -Plugins ab-d365-dev -WhatIf
    powershell -ExecutionPolicy Bypass -File scripts\Sync-AgentSkills.ps1 -Remove
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string[]] $Plugins = @('ab-d365-dev', 'ab-code-review', 'ab-delivery-docs'),
    [string] $Destination = (Join-Path $HOME '.agents\skills'),
    [switch] $Remove
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $Destination '.cloud-beacon-skills.json'

# ---- Folders this script owns (from an earlier run) ----
$owned = @()
if (Test-Path -LiteralPath $manifestPath) {
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $owned = @($manifest.skills)
}

function Remove-OwnedSkill([string] $name, [string] $why) {
    $target = Join-Path $Destination $name
    if ((Test-Path -LiteralPath $target) -and $PSCmdlet.ShouldProcess($target, "Remove ($why)")) {
        Remove-Item -LiteralPath $target -Recurse -Force
        Write-Host "removed   $name ($why)"
    }
}

function Save-Manifest([string[]] $skills) {
    if (-not $PSCmdlet.ShouldProcess($manifestPath, 'Write manifest')) { return }
    if ($skills.Count -eq 0) {
        if (Test-Path -LiteralPath $manifestPath) { Remove-Item -LiteralPath $manifestPath -Force }
        return
    }
    $data = [ordered]@{
        note    = 'Written by cloud-beacon-skills scripts/Sync-AgentSkills.ps1. Lists the skill folders it owns; it never touches other folders.'
        source  = $repoRoot
        updated = (Get-Date).ToString('s')
        skills  = @($skills | Sort-Object)
    }
    $json = $data | ConvertTo-Json
    [System.IO.File]::WriteAllText($manifestPath, $json, (New-Object System.Text.UTF8Encoding($false)))
}

if ($Remove) {
    foreach ($name in $owned) { Remove-OwnedSkill $name 'uninstall' }
    Save-Manifest @()
    Write-Host "Removed $($owned.Count) skill(s) from $Destination."
    exit 0
}

# ---- Skills to install ----
$wanted = [ordered]@{}
foreach ($plugin in $Plugins) {
    $skillsDir = Join-Path $repoRoot "plugins\$plugin\skills"
    if (-not (Test-Path -LiteralPath $skillsDir)) { throw "Plugin '$plugin' has no skills folder: $skillsDir" }
    foreach ($dir in Get-ChildItem -LiteralPath $skillsDir -Directory) {
        if (-not (Test-Path -LiteralPath (Join-Path $dir.FullName 'SKILL.md'))) { continue }
        if ($wanted.Contains($dir.Name)) {
            Write-Warning "Skill '$($dir.Name)' exists in more than one plugin; keeping the copy from $($wanted[$dir.Name].Parent.Parent.Name)."
            continue
        }
        $wanted[$dir.Name] = $dir
    }
}

if (-not (Test-Path -LiteralPath $Destination) -and $PSCmdlet.ShouldProcess($Destination, 'Create folder')) {
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
}

$installed = @()
$skipped = 0
foreach ($name in $wanted.Keys) {
    $source = $wanted[$name].FullName
    $target = Join-Path $Destination $name
    $isOwned = $owned -contains $name

    if ((Test-Path -LiteralPath $target) -and -not $isOwned) {
        Write-Warning "Skipping '$name': $target exists and wasn't installed by this script. Rename or remove it to install ours."
        $skipped++
        continue
    }

    $action = if ($isOwned) { 'updated  ' } else { 'installed' }
    if ($PSCmdlet.ShouldProcess($target, "Copy from $source")) {
        if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force }
        Copy-Item -LiteralPath $source -Destination $target -Recurse
        Write-Host "$action $name"
    }
    $installed += $name
}

# Skills installed earlier whose source is gone (renamed, removed, or plugin dropped)
foreach ($name in $owned) {
    if (-not $wanted.Contains($name)) { Remove-OwnedSkill $name 'no longer in the selected plugins' }
}

Save-Manifest $installed
Write-Host ''
Write-Host "$($installed.Count) skill(s) in $Destination from: $($Plugins -join ', ')$(if ($skipped) { "; $skipped skipped" })."
Write-Host 'Restart the agent tool if the new skills do not show up.'
