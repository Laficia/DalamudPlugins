#requires -Version 7.2
[CmdletBinding()]
param(
    [switch]$Check,
    [switch]$NoPush,
    # Retained for older publisher invocations. Other branches are always excluded.
    [switch]$SkipLegacyMirrors,
    [switch]$SkipTesting,
    [string]$CommitMessage = 'Refresh the Laficia unified plugin subscription'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$specs = [ordered]@{
    'RankA-helper'='RankA helper'
    'SrankFlag'='SrankFlag'
    'PartyFinderScheduleCN'='PartyFinderScheduleCN'
    'LuckyStarMOGAI'='LuckyStarMOGAI'
    'HuntModelSwapCN'='HuntModelSwapCN'
}
$files = @('pluginmaster.json')
$entries = @(foreach ($dir in $specs.Keys) {
    $path = "plugins/$dir/manifest.json"
    $files += $path
    $m = Get-Content -LiteralPath (Join-Path $root $path) -Raw -Encoding utf8 | ConvertFrom-Json
    if ($m -is [array] -or $m.InternalName -cne $specs[$dir] -or $m.DalamudApiLevel -ne 15 -or
        $m.AssemblyVersion -notmatch '^\d+\.\d+\.\d+\.\d+$' -or
        $m.DownloadLinkInstall -notmatch '^https://github\.com/Laficia/[^/]+/releases/download/' -or
        $m.DownloadLinkUpdate -notmatch '^https://github\.com/Laficia/[^/]+/releases/download/') {
        throw "Invalid plugin manifest: $path"
    }
    $m
})
$index = Join-Path $root 'pluginmaster.json'
$current = Get-Content -LiteralPath $index -Raw -Encoding utf8 | ConvertFrom-Json
if ($current.Count -ne $specs.Count -or (Compare-Object @($specs.Values) @($current.InternalName))) {
    throw 'Expected the unified main catalog. Refusing to overwrite a notice or an unfamiliar index.'
}
foreach ($m in $entries) {
    $prior = $current | Where-Object InternalName -ceq $m.InternalName
    if ([version]$m.AssemblyVersion -lt [version]$prior.AssemblyVersion) { throw "Version regression: $($m.InternalName)" }
}
$json = ConvertTo-Json -Depth 40 -InputObject $entries
if ($Check) {
    if ($json -cne (ConvertTo-Json -Depth 40 -InputObject $current)) { throw 'Index differs from the manifests.' }
    Write-Output 'OK: all five production manifests match the unified index.'
    return
}
function Invoke-FeedGit {
    $result = & git -C $root @args
    if ($LASTEXITCODE -ne 0) { throw "git failed: $($args[0])" }
    $result
}
if (!$NoPush) {
    if ((Invoke-FeedGit branch --show-current) -cne 'main' -or
        (Invoke-FeedGit remote get-url --push origin) -notmatch '^(https://github\.com/|git@github\.com:)Laficia/DalamudPlugins(\.git)?$') {
        throw 'Publish only from Laficia/DalamudPlugins main.'
    }
    Invoke-FeedGit fetch --no-tags origin main
    if ((Invoke-FeedGit rev-parse HEAD) -ne (Invoke-FeedGit rev-parse FETCH_HEAD)) {
        throw 'Sync the checkout with origin/main before publishing.'
    }
}
[IO.File]::WriteAllText($index, $json + "`n", [Text.UTF8Encoding]::new($false))
if ($NoPush) { return }
$changes = Invoke-FeedGit status --porcelain -- @files
if (!$changes) { Write-Output 'No catalog changes.'; return }
Invoke-FeedGit commit --only -m $CommitMessage -- @files
Invoke-FeedGit push origin HEAD:refs/heads/main
