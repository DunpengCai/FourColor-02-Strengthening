[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Prepare','Assemble')][string] $Phase,
    [Parameter(Mandatory)][string] $Destination,
    [string] $Commit = 'HEAD'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$project = Split-Path -Parent $PSScriptRoot
$archiveName = 'FourColor-02-Strengthening-source.zip'
$paperName = 'FourColor-02-Strengthening-paper.pdf'
$reportName = 'FourColor-02-Strengthening-verification.md'
$logsName = 'FourColor-02-Strengthening-logs.zip'

function Write-FileManifest {
    param([string] $Root, [string] $ManifestName)
    $destinationFile = Join-Path $Root $ManifestName
    Get-ChildItem -LiteralPath $Root -Recurse -File -Force |
        Where-Object { $_.FullName -ne $destinationFile } |
        Sort-Object FullName | ForEach-Object {
            $relative = [IO.Path]::GetRelativePath($Root,$_.FullName).Replace('\','/')
            '{0}  {1}' -f (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant(), $relative
        } | Set-Content -LiteralPath $destinationFile -Encoding utf8
}

if ($Phase -eq 'Prepare') {
    $root = (New-Item -ItemType Directory -Path $Destination).FullName
    $started = Get-Date -Format o
    $resolved = & git -C $project rev-parse --verify "$Commit^{commit}"
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve source commit $Commit" }
    $snapshot = Join-Path $root 'snapshot'
    $raw = Join-Path $root 'git-snapshot.zip'
    & git -C $project archive --format=zip "--output=$raw" $resolved
    $code = $LASTEXITCODE
    if ($code -ne 0) { throw "Git archive exited $code" }
    [IO.Compression.ZipFile]::ExtractToDirectory($raw,$snapshot)
    [ordered]@{
        verifiedSourceCommit = $resolved
        exportCommand = "git archive --format=zip $resolved"
        archiveSHA256 = (Get-FileHash -LiteralPath $raw -Algorithm SHA256).Hash
        cwd = $project
        started = $started
        ended = (Get-Date -Format o)
        exitCode = $code
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $root 'identity.json') -Encoding utf8
    Write-Output "CLEAN_SOURCE_READY $snapshot $resolved"
    return
}

$root = (Resolve-Path -LiteralPath $Destination).Path
$identityPath = Join-Path $root 'identity.json'
$identity = Get-Content -LiteralPath $identityPath -Raw | ConvertFrom-Json
$resolved = $identity.verifiedSourceCommit
$verification = Join-Path $root 'verification'
$paper = Join-Path $root 'paper'
$reviewPath = Join-Path $paper 'visual-review.md'
$builtPaper = Join-Path $paper $paperName
$run = Get-Content -LiteralPath (Join-Path $verification 'result.json') -Raw | ConvertFrom-Json
if (!$run.verified -or !$run.cleanSource -or !(Test-Path -LiteralPath $reviewPath -PathType Leaf)) {
    throw 'Clean proof verification and visual paper review are required to assemble the release.'
}
$source = Join-Path $root 'git-snapshot.zip'
if ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -cne $identity.archiveSHA256) {
    throw 'Source export hash changed'
}
foreach ($task in (Get-Content (Join-Path $verification 'commands.jsonl') | ConvertFrom-Json)) {
    if ($task.exitCode -ne $task.expectedExitCode) { throw "Unexpected command result in $($task.task)" }
    if ($task.cwd -cne (Join-Path $root 'snapshot')) { throw "Verification used a different source directory" }
}
$assets = (New-Item -ItemType Directory -Path (Join-Path $root 'assets')).FullName
$sourceStage = Join-Path $root 'source-stage'
[IO.Compression.ZipFile]::ExtractToDirectory($source,$sourceStage)
"All tracked files in this ZIP come from Git commit $resolved. SOURCE-EXPORT.txt and SOURCE-FILES.sha256 were generated at packaging." |
    Set-Content -LiteralPath (Join-Path $sourceStage 'SOURCE-EXPORT.txt') -Encoding utf8
Write-FileManifest $sourceStage 'SOURCE-FILES.sha256'
[IO.Compression.ZipFile]::CreateFromDirectory($sourceStage,(Join-Path $assets $archiveName))
Copy-Item -LiteralPath $builtPaper -Destination (Join-Path $assets $paperName)
$report = @(
    '# Direction 02 verification'
    ''
    "Verified source commit $resolved."
    ''
    '- research_goal_status: complete'
    '- verification_status: pass'
    '- novelty_status: formalization_contribution'
    '- upload_status: pending'
    ''
    "The proof runner completed a clean pinned-source build, strict paired axiom audit of $($run.theoremCount) declarations, Lean kernel replay, and $($run.runtimeCaseCount) CLI cases."
    ''
    'The transitive axiom allow-list is propext, Classical.choice, and Quot.sound. The attached logs contain the full theorem signatures, direct declaration dependencies, original audit transcript and command ledger.'
    ''
    'The planarity guarantee reuses the vendored FourColorStudy theorem. The new extensions compute witnesses for proper prescribed precolorings under the stated hypotheses. The verified complexity statement is the exact number of enumerated candidates. The 2026 near-linear and linear results appear as literature comparisons.'
    ''
    "Verification ended $($run.ended). The paper was generated from the same source export and each page was inspected."
)
$report | Set-Content -LiteralPath (Join-Path $assets $reportName) -Encoding utf8
$logsStage = (New-Item -ItemType Directory -Path (Join-Path $root 'logs-stage')).FullName
Copy-Item -LiteralPath $verification -Destination $logsStage -Recurse
Copy-Item -LiteralPath $identityPath -Destination $logsStage
if (Test-Path -LiteralPath (Join-Path $root 'greedy-trap-search.log')) {
    Copy-Item -LiteralPath (Join-Path $root 'greedy-trap-search.log') -Destination $logsStage
}
$paperLogs = (New-Item -ItemType Directory -Path (Join-Path $logsStage 'paper')).FullName
Get-ChildItem -LiteralPath $paper -File | Where-Object Extension -ne '.pdf' |
    Copy-Item -Destination $paperLogs
Copy-Item -LiteralPath (Join-Path $paper 'typeset/main.log') -Destination $paperLogs
Write-FileManifest $logsStage 'LOG-FILES.sha256'
[IO.Compression.ZipFile]::CreateFromDirectory($logsStage,(Join-Path $assets $logsName))
Write-FileManifest $assets 'SHA256SUMS.txt'
Write-Output "RELEASE_ASSETS_READY $assets $resolved"
