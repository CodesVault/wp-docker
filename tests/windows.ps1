# Run with PowerShell. No Docker daemon, downloads or administrator rights needed.
param([string]$ComposePath)

$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '..\wp-docker.ps1'
$root = Join-Path ([IO.Path]::GetTempPath()) "WP Docker $([guid]::NewGuid())"
$answers = [Collections.Generic.Queue[string]]::new()
$mock = @{ starts = 0; exitCode = 0 }

function Read-Host($Prompt) {
    if ($answers.Count -eq 0) { throw "Unexpected prompt: $Prompt" }
    $answers.Dequeue()
}

function docker {
    if ("$args" -ne 'compose up -d --build') { throw "Unexpected docker command: $args" }
    if (!(Test-Path -LiteralPath 'configs\app.dockerfile')) { throw 'Missing build context' }
    if ($ComposePath) {
        $config = & $ComposePath config --format json | ConvertFrom-Json
        if ($LASTEXITCODE -ne 0) { throw 'Compose rejected the generated files' }
        foreach ($name in 'web', 'mysql', 'phpmyadmin') {
            $ports = $config.services.$name.ports
            if ($ports.Count -ne 1 -or $ports[0].host_ip -ne '127.0.0.1') {
                throw "Expected one loopback port for $name"
            }
        }
        if ($config.services.mysql.volumes[0].type -ne 'volume') { throw 'Expected named database volume' }
    }
    $mock.starts++
    Set-Variable -Scope 1 -Name LASTEXITCODE -Value $mock.exitCode
}

function Invoke-WebRequest($Uri, $OutFile, [switch]$UseBasicParsing) {
    if ($Uri -ne $expectedUrl) { throw "Unexpected URL: $Uri" }
    Compress-Archive -LiteralPath (Join-Path $root 'wordpress') -DestinationPath $OutFile
}

function Expect-Failure($message) {
    try { & $cli }
    catch {
        if ($_.Exception.Message -notmatch $message) { throw }
        return
    }
    throw "Expected failure: $message"
}

New-Item -ItemType Directory -Path $root | Out-Null
Push-Location -LiteralPath $root
try {
    foreach ($value in 'sample-site', '', '', '') { $answers.Enqueue($value) }
    $output = & $cli
    $envFile = Join-Path $root 'sample-site\.env'
    $settings = ConvertFrom-StringData (Get-Content -LiteralPath $envFile -Raw)
    if ($settings.DOMAIN -ne 'sample-site.test') { throw 'Incorrect domain default' }
    if ($settings.PHP_VERSION -ne '8.1') { throw 'Incorrect PHP default' }
    if ($settings.NODEJS_VERSION -ne '22.x') { throw 'Incorrect NodeJS default' }
    if ($mock.starts -ne 1) { throw 'Expected one compose invocation' }
    if ((Get-Location).Path -ne $root) { throw 'Did not restore working directory' }

    Push-Location -LiteralPath 'sample-site'
    try {
        $routes = & $cli --routes
        foreach ($port in $settings.HTTP_PORT, $settings.PHPMYADMIN_PORT) {
            if (!$port -or "$routes" -notlike "*http://localhost:$port*") { throw "Wrong routes: $routes" }
        }
        if ("$routes" -ne "$output" -or $mock.starts -ne 1) { throw 'Unexpected routes output or restart' }
    } finally { Pop-Location }

    foreach ($value in '..\outside', 'CON', 'sample-site') {
        $answers.Enqueue($value)
        Expect-Failure 'prefix|exists'
    }
    foreach ($value in 'invalid', '8.0') { $answers.Enqueue($value) }
    Expect-Failure 'PHP version'
    foreach ($value in 'invalid', '', 'oops') { $answers.Enqueue($value) }
    Expect-Failure 'NodeJS version'
    foreach ($value in 'invalid', '', '', 'y', '..\path') { $answers.Enqueue($value) }
    Expect-Failure 'release number'
    if (Test-Path -LiteralPath 'invalid') { throw 'Created a project with invalid inputs' }

    New-Item -ItemType Directory -Path 'wordpress' | Out-Null
    Set-Content -LiteralPath 'wordpress\index.php' -Value 'fixture'
    $expectedUrl = 'https://wordpress.org/wordpress-6.5.1.zip'
    foreach ($value in 'custom', '8.3', '20.x', 'y', '6.5.1') { $answers.Enqueue($value) }
    & $cli
    $settings = ConvertFrom-StringData (Get-Content -LiteralPath 'custom\.env' -Raw)
    if ($settings.PHP_VERSION -ne '8.3' -or $settings.NODEJS_VERSION -ne '20.x' -or
        (Get-Content -LiteralPath 'custom\wordpress\index.php') -ne 'fixture') { throw 'Incorrect custom setup' }

    $expectedUrl = 'https://wordpress.org/latest.zip'
    foreach ($value in 'latest', '', '', 'Y', '') { $answers.Enqueue($value) }
    & $cli
    if (!(Test-Path -LiteralPath 'latest\wordpress\index.php')) { throw 'Missing WordPress files' }

    $mock.exitCode = 1
    foreach ($value in 'failure', '', '', 'n') { $answers.Enqueue($value) }
    Expect-Failure 'docker compose'
    if ($mock.starts -ne 4 -or $answers.Count -or (Get-Location).Path -ne $root) { throw 'Unexpected CLI state' }
    'Windows CLI tests passed'
} finally {
    Pop-Location
    Remove-Item -LiteralPath $root -Recurse -Force
}
