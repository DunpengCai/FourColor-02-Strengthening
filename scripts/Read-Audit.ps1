function Read-StrengtheningAudit {
    param([string] $Path, $Manifest)

    $allowed = @('Classical.choice', 'Quot.sound', 'propext')
    $messages = @(Get-Content -LiteralPath $Path -Encoding utf8 | ForEach-Object {
        $diagnostic = ConvertFrom-Json -InputObject $_
        if ($diagnostic.severity -cne 'information' -or $diagnostic.data -isnot [string]) {
            throw "Unexpected Lean diagnostic in audit: $_"
        }
        $diagnostic.data.Trim()
    })
    $printedSpecs = [ordered]@{}
    foreach ($name in $Manifest.specifications) {
        $escaped = [regex]::Escape($name)
        $matchesAtName = @($messages | Where-Object { $_ -cmatch "^(?:structure|def|theorem) $escaped(?:\.\{[^}]+\})?[\s:]" })
        if ($matchesAtName.Count -ne 1) { throw "Missing or ambiguous specification $name" }
        $printedSpecs[$name] = $matchesAtName[0]
    }
    $theoremList = foreach ($theorem in $Manifest.theorems) {
        $name = $theorem.name
        $escaped = [regex]::Escape($name)
        $types = @($messages | Where-Object { $_ -cmatch "^@?$escaped(?:\.\{[^}]+\})?\s*:" })
        $pattern = "^'$escaped' (?:does not depend on any axioms|depends on axioms:\s*\[(?<names>[^\]]*)\])$"
        $printed = @($messages | Where-Object { $_ -cmatch $pattern })
        $checked = @($messages | Where-Object { $_.StartsWith('STRENGTHENING_AUDIT ') } |
            ForEach-Object { $_.Substring('STRENGTHENING_AUDIT '.Length) | ConvertFrom-Json } |
            Where-Object { $_.name -ceq $name })
        if ($printed.Count -ne 1 -or $checked.Count -ne 1 -or $types.Count -ne 1) {
            throw "Missing or ambiguous type or axiom output for $name"
        }
        if ($checked[0].module -cne $theorem.module -or -not $checked[0].directDependencies.Count) {
            throw "Unexpected module or empty proof dependencies for $name"
        }
        $null = $printed[0] -cmatch $pattern
        $text = $Matches['names']
        $printedAxioms = @()
        if ($text) {
            $printedAxioms = @($text -split ',' | ForEach-Object {
                $_.Trim() -creplace '\.\{[^}]+\}$', ''
            })
        }
        $machineAxioms = @($checked[0].axioms)
        foreach ($axiom in ($printedAxioms + $machineAxioms)) {
            if ($axiom -cnotin $allowed) { throw "Forbidden or unrecognized axiom $axiom in $name" }
        }
        if (($printedAxioms | Sort-Object) -join ',' -cne (($machineAxioms | Sort-Object) -join ',')) {
            throw "Axiom collectors disagree for $name"
        }
        if (@($machineAxioms | Select-Object -Unique).Count -ne $machineAxioms.Count) {
            throw "Duplicate axiom in $name"
        }
        [ordered]@{
            name = $name
            module = $theorem.module
            fullType = $types[0]
            claimClass = $theorem.claimClass
            axioms = $machineAxioms
            directDependencies = $checked[0].directDependencies
        }
    }
    [ordered]@{ schema = 1; specifications = $printedSpecs; theorems = @($theoremList) }
}
