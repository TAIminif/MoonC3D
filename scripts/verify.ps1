param([switch]$Native, [string]$Python = 'python')
$ErrorActionPreference = 'Stop'
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$savedMoonHome = $env:MOON_HOME
$savedPath = $env:PATH
Push-Location -LiteralPath $projectRoot
try {
    if ($env:MOONC3D_MOON_HOME) {
        $env:MOON_HOME = $env:MOONC3D_MOON_HOME
    }
    if ($env:MOON_HOME) {
        $env:PATH = (Join-Path $env:MOON_HOME 'bin') + [IO.Path]::PathSeparator + $env:PATH
    }
    moon version --all
    & $Python -X utf8 scripts/check_moonc.py
    if ($LASTEXITCODE -ne 0) { throw 'Unsupported MoonBit compiler' }
    moon fmt --check
    if ($LASTEXITCODE -ne 0) { throw 'Formatting check failed' }
    moon check --deny-warn
    if ($LASTEXITCODE -ne 0) { throw 'Core check failed' }
    moon check --target js --deny-warn
    if ($LASTEXITCODE -ne 0) { throw 'JS check failed' }
    moon build
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    foreach ($backend in @('wasm-gc', 'wasm', 'js')) {
        moon test --target $backend --deny-warn
        if ($LASTEXITCODE -ne 0) { throw "Tests failed: $backend" }
    }
    if ($Native) {
        moon test --target native --deny-warn
        if ($LASTEXITCODE -ne 0) { throw 'Native tests failed' }
    }
    moon run examples/memory
    if ($LASTEXITCODE -ne 0) { throw 'Example failed' }
    moon run examples/compare
    if ($LASTEXITCODE -ne 0) { throw 'Comparison example failed' }
    moon build --target js --release
    if ($LASTEXITCODE -ne 0) { throw 'JavaScript CLI build failed' }
    & $Python -X utf8 scripts/interop.py
    if ($LASTEXITCODE -ne 0) { throw 'Interoperability failed' }
    & $Python -X utf8 scripts/compatibility_cases.py --download-official
    if ($LASTEXITCODE -ne 0) { throw 'Cross-encoding compatibility failed' }
    & $Python -X utf8 scripts/review_regressions.py
    if ($LASTEXITCODE -ne 0) { throw 'Independent precision regressions failed' }
    & $Python -X utf8 scripts/verify_consumer.py
    if ($LASTEXITCODE -ne 0) { throw 'External public API consumer failed' }
    $codeMetrics = & $Python -X utf8 scripts/count_code.py
    if ($LASTEXITCODE -ne 0) { throw 'Code count failed' }
    $codeMetrics | Set-Content -LiteralPath 'artifacts\code-count.json' -Encoding utf8
    ($codeMetrics -join "`n" | ConvertFrom-Json).totals | Format-Table
    moon package --list 2>&1 | ForEach-Object { "$_" } |
        Set-Content -LiteralPath 'artifacts\package-manifest.txt' -Encoding utf8
    if ($LASTEXITCODE -ne 0) { throw 'Source package file listing failed' }
    moon package
    if ($LASTEXITCODE -ne 0) { throw 'Source packaging failed' }
    & $Python -X utf8 scripts/check_package.py
    if ($LASTEXITCODE -ne 0) { throw 'Source archive integrity check failed' }
} finally {
    $env:MOON_HOME = $savedMoonHome
    $env:PATH = $savedPath
    Pop-Location
}
