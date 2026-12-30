#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

function Show-Routes {
    if (!(Test-Path -LiteralPath '.env' -PathType Leaf)) {
        throw 'Run --routes from a WP Docker project containing .env.'
    }
    $settings = @{}
    foreach ($line in Get-Content -LiteralPath '.env') {
        if ($line -match '^(HTTP_PORT|PHPMYADMIN_PORT)=([0-9]+)$') {
            $settings[$Matches[1]] = $Matches[2]
        }
    }
    if (!$settings.HTTP_PORT -or !$settings.PHPMYADMIN_PORT) {
        throw 'Missing HTTP_PORT or PHPMYADMIN_PORT in .env.'
    }
    "WordPress: http://localhost:$($settings.HTTP_PORT)"
    "PHPMyAdmin: http://localhost:$($settings.PHPMYADMIN_PORT)"
}

if ($args.Count -eq 1 -and $args[0] -eq '--routes') {
    Show-Routes
    return
}
if ($args.Count) { throw 'Usage: wp-docker.ps1 [--routes]' }
if (!(Get-Command docker -ErrorAction SilentlyContinue)) {
    throw 'Docker was not found. Install Docker Desktop and restart PowerShell.'
}

$domain = Read-Host 'Domain prefix'
if ($domain -cnotmatch '^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$' -or
    $domain -match '^(con|prn|aux|nul|com[1-9]|lpt[1-9])$') {
    throw 'Use a valid lowercase domain prefix that is also a Windows folder name.'
}
if (Test-Path -LiteralPath $domain) { throw "The path '$domain' already exists." }

$php = Read-Host 'PHP version [8.1]'
if (!$php) { $php = '8.1' }
if ($php -notmatch '^[0-9]+\.[0-9]+$' -or [version]$php -lt [version]'8.1') {
    throw 'Enter a PHP version of 8.1 or later, e.g. 8.3.'
}
$node = Read-Host 'NodeJS version [22.x]'
if (!$node) { $node = '22.x' }
if ($node -cnotmatch '^[0-9]+\.x$') { throw 'Enter a NodeJS version such as 22.x.' }

$download = (Read-Host 'Download WordPress? (y/N)') -match '^y(es)?$'
if ($download) {
    $release = Read-Host 'WordPress version [latest]'
    if (!$release -or $release -eq 'latest') {
        $archive = 'latest'
    } elseif ($release -match '^[0-9]+\.[0-9]+(\.[0-9]+)?$') {
        $archive = "wordpress-$release"
    } else {
        throw 'Enter latest or a WordPress release number, e.g. 6.5.1.'
    }
}

$template = Join-Path $PSScriptRoot 'master_docker'
if (!(Test-Path -LiteralPath $template -PathType Container)) {
    throw "Cannot find the bundled Docker templates at '$template'. Run this script from the extracted WP Docker directory."
}
New-Item -ItemType Directory -Path $domain | Out-Null
Push-Location -LiteralPath $domain
try {
    Copy-Item -LiteralPath (Join-Path $template 'configs') -Destination . -Recurse
    Copy-Item -LiteralPath (Join-Path $template 'docker-compose.yml') -Destination .
    Copy-Item -LiteralPath (Join-Path $template 'windows.yml') -Destination 'docker-compose.override.yml'
    @"
APP=$domain
DOMAIN=$domain.test
HTTP_PORT=$(Get-Random -Minimum 4000 -Maximum 5000)
MYSQL_PORT=$(Get-Random -Minimum 5000 -Maximum 6000)
PHPMYADMIN_PORT=$(Get-Random -Minimum 6000 -Maximum 7000)

PHP_VERSION=$php
NODEJS_VERSION=$node

DB_HOST=mysql
MYSQL_DATABASE=wp
MYSQL_USER=wp
MYSQL_PASSWORD=secret
MYSQL_ROOT_PASSWORD=secret
"@ | Set-Content -LiteralPath '.env' -Encoding Ascii

    if ($download) {
        Invoke-WebRequest -UseBasicParsing -Uri "https://wordpress.org/$archive.zip" -OutFile 'wp.zip'
        Expand-Archive -LiteralPath 'wp.zip' -DestinationPath .
        Remove-Item -LiteralPath 'wp.zip'
    } else {
        New-Item -ItemType Directory -Path 'wordpress' | Out-Null
    }

    docker compose up -d --build
    if ($LASTEXITCODE -ne 0) { throw 'docker compose up failed. Check the output above.' }
    Show-Routes
} finally {
    Pop-Location
}
