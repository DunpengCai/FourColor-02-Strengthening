[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $LogDirectory,
    [ValidateRange(1, 12)][int] $LeanThreads = 6,
    [switch] $SkipMathlibCache,
    [switch] $Clean
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'BuildLock.ps1')
. (Join-Path $PSScriptRoot 'Read-Audit.ps1')
$lake = (Get-Command lake -CommandType Application).Source
$log = (New-Item -ItemType Directory -Path $LogDirectory).FullName
$ledger = Join-Path $log 'commands.jsonl'
$originalThreads = $env:LEAN_NUM_THREADS

function Invoke-Step {
    param([string] $Task, [string[]] $Arguments, [int] $ExpectedExit = 0)
    $started = Get-Date
    $file = Join-Path $log "$Task.log"
    & $lake @Arguments 2>&1 | ForEach-Object { "$_" } |
        Tee-Object -FilePath $file | ForEach-Object { Write-Host $_ }
    $code = $LASTEXITCODE
    $ended = Get-Date
    [ordered]@{
        task = $Task
        executable = $lake
        arguments = $Arguments
        cwd = $root
        started = $started.ToString('o')
        ended = $ended.ToString('o')
        seconds = [Math]::Round(($ended - $started).TotalSeconds, 3)
        exitCode = $code
        expectedExitCode = $ExpectedExit
        output = (Split-Path -Leaf $file)
    } | ConvertTo-Json -Compress | Add-Content -LiteralPath $ledger -Encoding utf8
    if ($code -ne $ExpectedExit) { throw "$Task exited $code. See $file" }
}

try {
    Push-Location -LiteralPath $root
    if ($Clean) {
        foreach ($relative in @('.lake','vendor/FourColorStudy/.lake','vendor/FourColorStudy/upstream/fourcolor/.lake')) {
            if (Test-Path -LiteralPath $relative) { throw "Fresh source required, found $relative" }
        }
        if ($SkipMathlibCache) { throw 'The clean release procedure records the pinned Mathlib cache fetch.' }
    }
    $rootDisk = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($root))
    $hostOS = Get-CimInstance Win32_OperatingSystem
    $hostCpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    [ordered]@{
        mode = $(if ($Clean) { 'clean-source' } else { 'current-checkout' })
        leanThreads = $LeanThreads
        logicalProcessors = [Environment]::ProcessorCount
        os = "$($hostOS.Caption) $($hostOS.Version)"
        processor = $hostCpu.Name
        freePhysicalMemoryKiB = $hostOS.FreePhysicalMemory
        totalVisibleMemoryKiB = $hostOS.TotalVisibleMemorySize
        freeDiskBytes = $rootDisk.AvailableFreeSpace
        powerShell = $PSVersionTable.PSVersion.ToString()
        phase = 'start'
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $log 'environment.json') -Encoding utf8
    foreach ($row in (Get-Content -LiteralPath 'vendor/baseline-files.sha256')) {
        if ($row -cnotmatch '^(?<sha>[0-9a-f]{64})  (?<file>.+)$') { throw "Invalid vendor manifest row $row" }
        $file = Join-Path 'vendor/FourColorStudy' $Matches.file
        $actual = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -cne $Matches.sha) { throw "Changed vendor input $file" }
    }
    $env:LEAN_NUM_THREADS = [string]$LeanThreads
    Invoke-FourColorBuildLock {
        Invoke-Step 'lean-version' @('env','lean','--version')
        Invoke-Step 'lake-version' @('--version')
        if ((Get-Content -LiteralPath (Join-Path $log 'lean-version.log') -Raw) -cnotmatch 'version 4\.35\.0-rc2') {
            throw 'Unexpected Lean version'
        }
        $mathlibHead = & git -C '.lake/packages/mathlib' rev-parse HEAD
        if ($LASTEXITCODE -ne 0 -or $mathlibHead -cne '065356127b1dc0016f66b7283ce0ce2c4055aa55') {
            throw 'Unexpected Mathlib Git revision'
        }
        "mathlib HEAD $mathlibHead" | Set-Content -LiteralPath (Join-Path $log 'dependency-pins.log') -Encoding utf8
        if (-not $SkipMathlibCache) {
            Invoke-Step 'mathlib-cache' @('--no-ansi','exe','cache','get')
        }
        Invoke-Step 'build' @('--no-ansi','--fail-fast','build','FourColorStrengthening',
            '+FourColorStrengthening.AuditCommands','+FourColor.Reducibility',
            '+FourColorStudy.GraphFinal')
        Invoke-Step 'audit' @('env','lean','--json','AuditEndpoints.lean')
        $manifest = Get-Content -Raw theorem-manifest.json | ConvertFrom-Json
        Read-StrengtheningAudit (Join-Path $log 'audit.log') $manifest |
            ConvertTo-Json -Depth 20 |
            Set-Content -LiteralPath (Join-Path $log 'theorem-audit.json') -Encoding utf8
        Invoke-Step 'replay' @('env','leanchecker','--verbose','FourColorStrengthening.Correctness',
            'FourColorStrengthening.Precoloring','FourColorStrengthening.BoundaryExamples',
            'FourColorStrengthening.PlaneGuarantee')
    }
    $cases = [ordered]@{
        empty = @{ status = 'colored'; colors = @() }
        disconnected = @{ status = 'colored'; colors = @(0,1,0,1,0) }
        k4 = @{ status = 'colored'; colors = @(0,1,2,3) }
        k5 = @{ status = 'no-four-coloring' }
        k33 = @{ status = 'colored'; colors = @(0,0,0,1,1,1) }
        'greedy-trap' = @{ status = 'colored'; colors = @(0,1,2,3,1,0) }
        'check-color' = @{ status = 'checked'; valid = $true }
        'check-conflict' = @{ status = 'checked'; valid = $false }
        'check-outside-palette' = @{ status = 'checked'; valid = $false }
        'check-wrong-length' = @{ status = 'checked'; valid = $false }
        'bad-loop' = @{ status = 'invalid-graph'; exit = 2 }
        'bad-endpoint' = @{ status = 'invalid-graph'; exit = 2 }
    }
    $results = foreach ($name in $cases.Keys) {
        $expected = $cases[$name]
        $exitCode = 0
        if ($expected.ContainsKey('exit')) { $exitCode = $expected.exit }
        Invoke-Step "cli-$name" @('env','lean','--run','app/Main.lean',"examples/$name.json") $exitCode
        $observed = Get-Content -LiteralPath (Join-Path $log "cli-$name.log") -Raw | ConvertFrom-Json
        if ($observed.status -cne $expected.status) { throw "Wrong status in $name" }
        if ($expected.ContainsKey('valid') -and $observed.valid -ne $expected.valid) {
            throw "Wrong certificate-validation result in $name"
        }
        if ($expected.ContainsKey('colors')) {
            if ($null -eq $observed.colors -or ($observed.colors -join ',') -cne ($expected.colors -join ',')) {
                throw "Wrong certificate in $name"
            }
            $request = Get-Content -Raw "examples/$name.json" | ConvertFrom-Json
            if ($observed.colors.Count -ne $request.vertices) { throw "Wrong certificate length in $name" }
            foreach ($edge in $request.edges) {
                if ($observed.colors[$edge[0]] -eq $observed.colors[$edge[1]]) { throw "Invalid edge color in $name" }
            }
        }
        [ordered]@{ case = $name; exitCode = $exitCode; output = $observed }
    }
    ConvertTo-Json -InputObject @($results) -Depth 20 |
        Set-Content -LiteralPath (Join-Path $log 'runtime-results.json') -Encoding utf8
    [ordered]@{
        verified = $true
        cleanSource = [bool]$Clean
        ended = (Get-Date -Format o)
        theoremCount = $manifest.theorems.Count
        runtimeCaseCount = $cases.Count
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $log 'result.json') -Encoding utf8
    Write-Output "STRENGTHENING_VERIFICATION_PASSED $log"
}
finally {
    $env:LEAN_NUM_THREADS = $originalThreads
    Pop-Location
}
