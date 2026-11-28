[CmdletBinding()]
param([Parameter(Mandatory)][string] $OutputDirectory)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path -Parent $PSScriptRoot
$output = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
$build = (New-Item -ItemType Directory -Path (Join-Path $output 'typeset')).FullName
$latexmk = (Get-Command latexmk -CommandType Application | Select-Object -First 1).Source
$pdftoppm = (Get-Command pdftoppm -CommandType Application | Select-Object -First 1).Source
$pdfinfo = (Get-Command pdfinfo -CommandType Application | Select-Object -First 1).Source
$pdftotext = (Get-Command pdftotext -CommandType Application | Select-Object -First 1).Source
$ledger = Join-Path $output 'commands.jsonl'

function Run-PaperStep {
    param([string] $Program, [string[]] $Arguments, [string] $LogName)
    $started = Get-Date -Format o
    New-Item -ItemType File -Path (Join-Path $output $LogName) | Out-Null
    & $Program @Arguments 2>&1 | ForEach-Object { "$_" } |
        Set-Content -LiteralPath (Join-Path $output $LogName) -Encoding utf8
    $code = $LASTEXITCODE
    [ordered]@{
        command = $Program
        arguments = $Arguments
        cwd = (Get-Location).Path
        started = $started
        ended = (Get-Date -Format o)
        exitCode = $code
    } | ConvertTo-Json -Compress | Add-Content -LiteralPath $ledger -Encoding utf8
    if ($code -ne 0) { throw "Paper step exited $code. See $LogName." }
}

Push-Location -LiteralPath (Join-Path $root 'paper')
try {
    Run-PaperStep $latexmk @('-xelatex','-halt-on-error','-interaction=nonstopmode',"-outdir=$build",'main.tex') 'latexmk.log'
    $pdf = Join-Path $build 'main.pdf'
    $knownLayoutProblems = @(Select-String -LiteralPath (Join-Path $build 'main.log') -Pattern 'Overfull \\[hv]box|There were undefined references|Citation .* undefined|Missing character|LaTeX Error')
    if ($knownLayoutProblems.Count) {
        throw ("PDF build reported layout or reference issues: " + ($knownLayoutProblems.Line -join ', '))
    }
    Run-PaperStep $pdfinfo @($pdf) 'pdfinfo.log'
    Run-PaperStep $pdftotext @('-layout',$pdf,(Join-Path $output 'paper.txt')) 'pdftotext.log'
    Run-PaperStep $pdftoppm @('-r','125','-png',$pdf,(Join-Path $output 'paper-page')) 'render.log'
    Copy-Item -LiteralPath $pdf -Destination (Join-Path $output 'FourColor-02-Strengthening-paper.pdf')
}
finally {
    Pop-Location
}
