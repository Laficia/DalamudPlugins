param(
    [switch]$BootstrapRepo,
    [switch]$SkipTesting,
    [switch]$SkipLegacyMirrors,
    [string]$CommitMessage = 'Sync all Dalamud plugin feeds to latest versions'
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$root = Split-Path $PSScriptRoot -Parent
$utf8 = [Text.UTF8Encoding]::new($false)
$hubRepo = 'Laficia/DalamudPlugins'

# Ordered plugin definitions and their isolated maintenance branches
$pluginSpecs = @(
    @{ Dir = 'RankA-helper';          Branch = 'plugin/ranka-helper';    Title = 'RankA/S Helper';          InternalName = 'RankA helper' },
    @{ Dir = 'SrankFlag';             Branch = 'plugin/magicbucket';     Title = '魔法水桶 (SrankFlag)';     InternalName = 'SrankFlag' },
    @{ Dir = 'PartyFinderScheduleCN'; Branch = 'plugin/partyfinder';     Title = 'Party Finder';            InternalName = 'PartyFinderScheduleCN' },
    @{ Dir = 'LuckyStarMOGAI';        Branch = 'plugin/luckystarmogai';  Title = 'LuckyStarMOGAI';          InternalName = 'LuckyStarMOGAI' },
    @{ Dir = 'HuntModelSwapCN';       Branch = 'plugin/huntmodelswap';   Title = '狩猎模型替换 (HuntModelSwapCN)'; InternalName = 'HuntModelSwapCN' }
)

# 1. Rebuild pluginmaster.json from plugins/*/manifest.json
$allEntries = @()
$byInternalName = @{}
foreach ($spec in $pluginSpecs) {
    $manifestPath = Join-Path $root ("plugins\" + $spec.Dir + "\manifest.json")
    if (!(Test-Path $manifestPath)) { throw "Missing manifest: $manifestPath" }
    $entry = ([IO.File]::ReadAllText($manifestPath, $utf8)) | ConvertFrom-Json
    if ($entry.InternalName -ne $spec.InternalName) { throw "InternalName mismatch in $manifestPath" }
    if ($entry.DalamudApiLevel -ne 15) { throw "Unexpected DalamudApiLevel in $manifestPath" }
    $allEntries += $entry
    $byInternalName[$spec.InternalName] = @{ Spec = $spec; Entry = $entry; RawJson = [IO.File]::ReadAllText($manifestPath, $utf8) }
}
$masterText = (ConvertTo-Json -InputObject $allEntries -Depth 20) + "`n"
[IO.File]::WriteAllText((Join-Path $root 'pluginmaster.json'), $masterText, $utf8)

# 2. Read GitHub credential from Windows Credential Manager (in memory only)
if (-not ('WinCredSyncFeeds' -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class WinCredSyncFeeds {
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
$token = [WinCredSyncFeeds]::ReadPassword('git:https://github.com')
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
    return ($resp.Content | ConvertFrom-Json)
}

function Get-BranchSha([string]$Repo, [string]$Branch) {
    try {
        return (Invoke-GH GET "https://api.github.com/repos/$Repo/git/ref/heads/$Branch").object.sha
    } catch {
        return $null
    }
}

function Push-FullTree([string]$Repo, [string]$Branch, $TreeEntries, [string]$Message, [string]$BaseBranch = $null) {
    $api = "https://api.github.com/repos/$Repo"
    $parentSha = Get-BranchSha $Repo $Branch
    if (-not $parentSha -and $BaseBranch) { $parentSha = Get-BranchSha $Repo $BaseBranch }
    $treeBody = @{ tree = @($TreeEntries) }
    $tree = Invoke-GH POST "$api/git/trees" $treeBody
    $commitBody = @{ message = $Message; tree = $tree.sha }
    if ($parentSha) { $commitBody.parents = @($parentSha) } else { $commitBody.parents = @() }
    $commit = Invoke-GH POST "$api/git/commits" $commitBody
    if (Get-BranchSha $Repo $Branch) {
        $null = Invoke-GH PATCH "$api/git/refs/heads/$Branch" @{ sha = $commit.sha; force = $false }
    } else {
        $null = Invoke-GH POST "$api/git/refs" @{ ref = "refs/heads/$Branch"; sha = $commit.sha }
    }
    return $commit.sha
}

function Push-OverlayCommit([string]$Repo, [string]$Branch, $OverlayEntries, [string]$Message) {
    $api = "https://api.github.com/repos/$Repo"
    $parentSha = Get-BranchSha $Repo $Branch
    if (-not $parentSha) { throw "Branch $Branch not found in $Repo" }
    $parentCommit = Invoke-GH GET "$api/git/commits/$parentSha"
    $tree = Invoke-GH POST "$api/git/trees" @{ base_tree = $parentCommit.tree.sha; tree = @($OverlayEntries) }
    if ($tree.sha -eq $parentCommit.tree.sha) {
        Write-Output "No changes needed for ${Repo}@${Branch}"
        return $parentSha
    }
    $commit = Invoke-GH POST "$api/git/commits" @{ message = $Message; tree = $tree.sha; parents = @($parentSha) }
    $null = Invoke-GH PATCH "$api/git/refs/heads/$Branch" @{ sha = $commit.sha; force = $false }
    return $commit.sha
}

# 3. Bootstrap Laficia/DalamudPlugins if requested and missing
$hubExists = $true
try { $null = Invoke-GH GET "https://api.github.com/repos/$hubRepo" } catch { $hubExists = $false }
if (-not $hubExists) {
    if (-not $BootstrapRepo) { throw "Repository $hubRepo does not exist. Re-run with -BootstrapRepo to create it." }
    $created = Invoke-GH POST 'https://api.github.com/user/repos' @{
        name        = 'DalamudPlugins'
        description = 'FFXIV CN (API 15) Dalamud third-party plugin repository (RankA/S Helper, MagicBucket, Party Finder, LuckyStarMOGAI, HuntModelSwapCN).'
        private     = $false
        auto_init   = $true
        has_issues  = $true
        has_wiki    = $false
    }
    Write-Output "Created repository: $($created.html_url)"
    Start-Sleep -Seconds 3
}

# 4. Collect all local files under DalamudPlugins for main & testing branches
$hubFiles = @()
Get-ChildItem -LiteralPath $root -Recurse -File -Force | Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' } | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
    $content = [IO.File]::ReadAllText($_.FullName, $utf8)
    $hubFiles += @{ path = $rel; mode = '100644'; type = 'blob'; content = $content }
}

$mainCommit = Push-FullTree $hubRepo 'main' $hubFiles $CommitMessage
Write-Output "Hub main commit: $mainCommit"

if (-not $SkipTesting) {
    $testingCommit = Push-FullTree $hubRepo 'testing' $hubFiles "Sync testing channel with main ($CommitMessage)" 'main'
    Write-Output "Hub testing commit: $testingCommit"
}

# 5. Update isolated per-plugin branches (plugin/*)
foreach ($spec in $pluginSpecs) {
    $item = $byInternalName[$spec.InternalName]
    $singleFeed = (ConvertTo-Json -InputObject @($item.Entry) -Depth 20) + "`n"
    $branchReadme = @"
# $($spec.Title) — 插件独立维护分支

- 分支名：``$($spec.Branch)``
- InternalName：``$($spec.InternalName)``
- 当前版本：``$($item.Entry.AssemblyVersion)``
- 源码仓库：$($item.Entry.RepoUrl)
- 单插件订阅地址：``https://raw.githubusercontent.com/$hubRepo/$($spec.Branch)/pluginmaster.json``
- 统一总订阅地址：``https://raw.githubusercontent.com/$hubRepo/main/pluginmaster.json``

本分支仅维护 **$($spec.Title)** 的独立清单与单插件订阅，合入 ``main`` 分支后统一发布至总插件库。
"@
    $branchEntries = @(
        @{ path = 'README.md'; mode = '100644'; type = 'blob'; content = ($branchReadme.Trim() + "`n") }
        @{ path = 'pluginmaster.json'; mode = '100644'; type = 'blob'; content = $singleFeed }
        @{ path = "plugins/$($spec.Dir)/manifest.json"; mode = '100644'; type = 'blob'; content = $item.RawJson }
    )
    $bCommit = Push-FullTree $hubRepo $spec.Branch $branchEntries "Sync $($spec.InternalName) $($item.Entry.AssemblyVersion) on $($spec.Branch)"
    Write-Output "Plugin branch $($spec.Branch): $bCommit"
}

# 6. Mirror to legacy compatible subscriptions
if (-not $SkipLegacyMirrors) {
    # Only the old subscription distributed HuntHelperCN. Never add it to the main catalog.
    $legacyIndex = Invoke-GH GET 'https://api.github.com/repos/Laficia/RankA-helper/contents/pluginmaster.json?ref=main'
    if ($legacyIndex.encoding -ne 'base64' -or -not $legacyIndex.content) { throw 'Could not read the original index' }
    $existing = $utf8.GetString([Convert]::FromBase64String($legacyIndex.content)) | ConvertFrom-Json
    $notice = @($existing | Where-Object { $_.InternalName -ceq 'HuntHelperCN' })
    if ($notice.Count -gt 1) { throw 'Duplicate HuntHelperCN entries in the original index' }
    $legacyText = (ConvertTo-Json -InputObject @($allEntries + $notice) -Depth 20) + "`n"
    $rankACommit = Push-OverlayCommit 'Laficia/RankA-helper' 'main' @(
        @{ path = 'pluginmaster.json'; mode = '100644'; type = 'blob'; content = $legacyText }
    ) 'Sync the active plugins and retain the migration notice in the original subscription'
    Write-Output "Legacy mirror RankA-helper@main: $rankACommit"

    $hmsFeed = (ConvertTo-Json -InputObject @($byInternalName['HuntModelSwapCN'].Entry) -Depth 20) + "`n"
    $hmsCommit = Push-OverlayCommit 'Laficia/HuntModelSwapCN' 'main' @(
        @{ path = 'pluginmaster.json'; mode = '100644'; type = 'blob'; content = $hmsFeed }
    ) 'Sync HuntModelSwapCN pluginmaster.json with Laficia/DalamudPlugins'
    Write-Output "Legacy mirror HuntModelSwapCN@main: $hmsCommit"

    $mbFeed = (ConvertTo-Json -InputObject @($byInternalName['SrankFlag'].Entry) -Depth 20) + "`n"
    $mbCommit = Push-OverlayCommit 'Laficia/MagicBucket' 'main' @(
        @{ path = 'repo.json'; mode = '100644'; type = 'blob'; content = $mbFeed }
    ) 'Sync MagicBucket repo.json with Laficia/DalamudPlugins'
    Write-Output "Legacy mirror MagicBucket@main: $mbCommit"
}

Write-Output 'ALL_FEEDS_SYNCED=OK'
