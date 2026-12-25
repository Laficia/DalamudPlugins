param(
    [switch]$Check,
    [switch]$NoPush,
    # Retained for backward compatibility with older scripts; other branches and legacy repos are NEVER touched.
    [switch]$SkipTesting,
    [switch]$SkipLegacyMirrors,
    [string]$CommitMessage = 'Sync unified Dalamud plugin catalog'
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$root = Split-Path $PSScriptRoot -Parent
$utf8 = [Text.UTF8Encoding]::new($false)
$hubRepo = 'Laficia/DalamudPlugins'
$targetBranch = 'main'

# Ordered official plugin entries (one standalone repo per plugin, ONLY published to Laficia/DalamudPlugins@main)
$pluginSpecs = @(
    @{
        Dir          = 'RankAS-Helper'
        InternalName = 'RankA helper'
        Commands     = '`/hht` `/hhs` `/hh`'
        Summary      = '国服 A/S 怪狩猎车、报点宏与 Sonar/雀巢同步'
        RepoSlug     = 'Laficia/RankAS-Helper'
    },
    @{
        Dir          = 'STrainHelper'
        InternalName = 'STrainHelper'
        Commands     = '`/hhs` `/hh`'
        Summary      = '纯绿色无自动化 S 怪车头辅助（S 车录制、带车、雷达与点位中心）'
        RepoSlug     = 'Laficia/STrainHelper'
    },
    @{
        Dir          = 'MagicBucket'
        InternalName = 'SrankFlag'
        Commands     = '`/水桶` `/srankflag`'
        Summary      = '四大区 S 怪开闸计时、条件提醒、绿点排点图与联机计数'
        RepoSlug     = 'Laficia/MagicBucket'
    },
    @{
        Dir          = 'PartyFinderScheduleCN'
        InternalName = 'PartyFinderScheduleCN'
        Commands     = '`/zm`'
        Summary      = '定时排班招募、自动续期、预设草稿与屏蔽词检查'
        RepoSlug     = 'Laficia/PartyFinderScheduleCN'
    },
    @{
        Dir          = 'LuckyStarMOGAI'
        InternalName = 'LuckyStarMOGAI'
        Commands     = '`/luckystar`'
        Summary      = 'S 怪触发农怪（含红玉海三洞）、进闸查询与 B 怪巡航'
        RepoSlug     = 'Laficia/LuckyStarMOGAI'
    },
    @{
        Dir          = 'HuntModelSwapCN'
        InternalName = 'HuntModelSwapCN'
        Commands     = '`/hms`'
        Summary      = '本地替换小怪或木人为狩猎怪外观，支持动作与台词演示'
        RepoSlug     = 'Laficia/HuntModelSwapCN'
    }
)

# 1. Load & validate all plugin manifests
$allEntries = @()
$tableRows = @(
    '| 插件名称 | 版本 | 打开命令 | 简介 | 独立源码仓库 |',
    '| --- | --- | --- | --- | --- |'
)
foreach ($spec in $pluginSpecs) {
    $manifestPath = Join-Path $root ("plugins\" + $spec.Dir + "\manifest.json")
    if (!(Test-Path -LiteralPath $manifestPath)) { throw "Missing manifest: $manifestPath" }
    $entry = ([IO.File]::ReadAllText($manifestPath, $utf8)) | ConvertFrom-Json
    if ($entry -is [array]) { throw "Manifest must be a single JSON object: $manifestPath" }
    if ($entry.InternalName -cne $spec.InternalName) { throw "InternalName mismatch in $manifestPath" }
    if ($entry.DalamudApiLevel -ne 15) { throw "Unexpected DalamudApiLevel in $manifestPath" }
    if ($entry.AssemblyVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { throw "Invalid AssemblyVersion in $manifestPath" }
    foreach ($field in @('DownloadLinkInstall', 'DownloadLinkUpdate', 'DownloadLinkTesting')) {
        if ($entry.$field -notmatch '^https://github\.com/Laficia/[^/]+/releases/download/') {
            throw "Invalid $field in ${manifestPath}: $($entry.$field)"
        }
    }
    $allEntries += $entry
    $tableRows += "| **$($entry.Name)** | ``$($entry.AssemblyVersion)`` | $($spec.Commands) | $($spec.Summary) | [$($spec.RepoSlug)](https://github.com/$($spec.RepoSlug)) |"
}

$masterText = ((ConvertTo-Json -InputObject $allEntries -Depth 20) -replace "`r`n", "`n").TrimEnd() + "`n"
$masterPath = Join-Path $root 'pluginmaster.json'

$sTrainEntry = $allEntries | Where-Object { $_.InternalName -ceq 'STrainHelper' } | Select-Object -First 1
if ($null -eq $sTrainEntry) { throw 'Missing STrainHelper manifest for standalone feed' }
$sTrainList = [System.Collections.Generic.List[object]]::new()
$sTrainList.Add($sTrainEntry)
$sTrainText = ((ConvertTo-Json -InputObject $sTrainList -Depth 20) -replace "`r`n", "`n").TrimEnd() + "`n"
if (-not $sTrainText.TrimStart().StartsWith('[')) { throw 'STrainHelper.json must be a JSON array' }
$sTrainPath = Join-Path $root 'STrainHelper.json'

if ($Check) {
    if (!(Test-Path -LiteralPath $masterPath)) { throw 'Missing local pluginmaster.json' }
    if (!(Test-Path -LiteralPath $sTrainPath)) { throw 'Missing local STrainHelper.json' }
    $diskText = (([IO.File]::ReadAllText($masterPath, $utf8)) -replace "`r`n", "`n").TrimEnd() + "`n"
    if ($diskText -cne $masterText) {
        throw 'pluginmaster.json differs from plugins/*/manifest.json'
    }
    $diskSTrainText = (([IO.File]::ReadAllText($sTrainPath, $utf8)) -replace "`r`n", "`n").TrimEnd() + "`n"
    if ($diskSTrainText -cne $sTrainText) {
        throw 'STrainHelper.json differs from plugins/STrainHelper/manifest.json'
    }
    Write-Output "CHECK_OK: all $($allEntries.Count) manifests match pluginmaster.json and STrainHelper.json"
    return
}

# 2. Write local pluginmaster.json, STrainHelper.json and refresh README.md version table
[IO.File]::WriteAllText($masterPath, $masterText, $utf8)
[IO.File]::WriteAllText($sTrainPath, $sTrainText, $utf8)

$readmePath = Join-Path $root 'README.md'
if (Test-Path -LiteralPath $readmePath) {
    $readme = ([IO.File]::ReadAllText($readmePath, $utf8)) -replace "`r`n", "`n"
    $tableBlock = "<!-- PLUGIN_TABLE_START -->`n" + ($tableRows -join "`n") + "`n<!-- PLUGIN_TABLE_END -->"
    if ($readme -match '(?s)<!-- PLUGIN_TABLE_START -->.*?<!-- PLUGIN_TABLE_END -->') {
        $readme = [regex]::Replace($readme, '(?s)<!-- PLUGIN_TABLE_START -->.*?<!-- PLUGIN_TABLE_END -->', [Text.RegularExpressions.MatchEvaluator]{ param($m) $tableBlock })
        [IO.File]::WriteAllText($readmePath, $readme, $utf8)
    }
}

if ($NoPush) {
    Write-Output 'NOPUSH_OK: rebuilt local pluginmaster.json, STrainHelper.json and README.md'
    return
}

# 3. Read GitHub token from Windows Credential Manager (in memory only)
if (-not ('WinCredSyncMainOnly' -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class WinCredSyncMainOnly {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct CREDENTIAL {
        public uint Flags; public uint Type; public string TargetName; public string Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public uint CredentialBlobSize; public IntPtr CredentialBlob; public uint Persist;
        public uint AttributeCount; public IntPtr Attributes; public string TargetAlias; public string UserName;
    }
    [DllImport("Advapi32.dll", EntryPoint = "CredReadW", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool CredRead(string target, uint type, uint reservedFlag, out IntPtr credentialPtr);
    [DllImport("Advapi32.dll", SetLastError = true)]
    public static extern void CredFree(IntPtr cred);
    public static string ReadPassword(string target) {
        IntPtr ptr;
        if (!CredRead(target, 1, 0, out ptr)) return null;
        try {
            var c = Marshal.PtrToStructure<CREDENTIAL>(ptr);
            if (c.CredentialBlob == IntPtr.Zero || c.CredentialBlobSize == 0) return null;
            return Marshal.PtrToStringUni(c.CredentialBlob, (int)c.CredentialBlobSize / 2);
        } finally { CredFree(ptr); }
    }
}
"@
}
$token = [WinCredSyncMainOnly]::ReadPassword('git:https://github.com')
if (-not $token) { throw 'GitHub authentication unavailable in Windows Credential Manager' }
$headers = @{
    'User-Agent'           = 'Antigravity-DalamudPlugins-Sync'
    'Accept'               = 'application/vnd.github+json'
    'Authorization'        = ('Bearer ' + $token)
    'X-GitHub-Api-Version' = '2022-11-28'
}

function Invoke-GH([string]$Method, [string]$Uri, $Body = $null) {
    $req = @{ Method = $Method; Uri = $Uri; Headers = $headers; TimeoutSec = 60; UseBasicParsing = $true }
    if ($null -ne $Body) {
        $req.ContentType = 'application/json; charset=utf-8'
        $req.Body = $utf8.GetBytes(($Body | ConvertTo-Json -Depth 40 -Compress))
    }
    $resp = Invoke-WebRequest @req
    if ([string]::IsNullOrWhiteSpace($resp.Content)) { return $null }
    return ($utf8.GetString($resp.RawContentStream.ToArray()) | ConvertFrom-Json)
}

# 4. Guard against version regression against remote main
$api = "https://api.github.com/repos/$hubRepo"
$parentSha = (Invoke-GH GET "$api/git/ref/heads/$targetBranch").object.sha
$remoteFile = Invoke-GH GET "$api/contents/pluginmaster.json?ref=$parentSha"
$remoteEntries = @($utf8.GetString([Convert]::FromBase64String(($remoteFile.content -replace '\s', ''))) | ConvertFrom-Json | ForEach-Object { $_ })
foreach ($entry in $allEntries) {
    $prior = $remoteEntries | Where-Object { $_.InternalName -ceq $entry.InternalName } | Select-Object -First 1
    if ($prior -and ([version]$entry.AssemblyVersion -lt [version]$prior.AssemblyVersion)) {
        throw "Version regression blocked for $($entry.InternalName): $($entry.AssemblyVersion) < $($prior.AssemblyVersion)"
    }
}

# 5. Collect clean files under DalamudPlugins and push to main ONLY
$hubFiles = @()
Get-ChildItem -LiteralPath $root -Recurse -File -Force | Where-Object {
    $_.FullName -notmatch '[\\/]\.git[\\/]'
} | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
    $content = ([IO.File]::ReadAllText($_.FullName, $utf8)) -replace "`r`n", "`n"
    $hubFiles += @{ path = $rel; mode = '100644'; type = 'blob'; content = $content }
}

$tree = Invoke-GH POST "$api/git/trees" @{ tree = @($hubFiles) }
$parentCommit = Invoke-GH GET "$api/git/commits/$parentSha"
if ($tree.sha -eq $parentCommit.tree.sha) {
    Write-Output 'NO_CHANGES_NEEDED'
    return
}
$commit = Invoke-GH POST "$api/git/commits" @{
    message = $CommitMessage
    tree    = $tree.sha
    parents = @($parentSha)
}
$null = Invoke-GH PATCH "$api/git/refs/heads/$targetBranch" @{ sha = $commit.sha; force = $false }
Write-Output "HUB_MAIN_COMMIT=$($commit.sha)"
Write-Output 'MAIN_FEED_SYNCED=OK'
