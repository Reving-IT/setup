# RevIng Starter: enthaelt nichts Internes, fragt nach dem Passwort und laedt dann die eigentliche Datei.
# Hier den passwortgeschuetzten Nextcloud-Link zu setup.ps1 eintragen:
$link = 'https://cloud.reving.de/s/MPPax6DE6dGb8dd'

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
if ($link -notmatch '^(https?://[^/]+)/(?:index\.php/)?s/([A-Za-z0-9]+)/?$') { throw 'In start.ps1 fehlt noch der richtige Nextcloud-Link.' }
$server = $Matches[1]; $token = $Matches[2]
$datei = Join-Path $env:TEMP ('reving-' + [Guid]::NewGuid().ToString('N') + '.ps1')
$fertig = $false
for ($versuch = 1; $versuch -le 3 -and -not $fertig; $versuch++) {
    $geheim = Read-Host 'Passwort' -AsSecureString
    $klar = (New-Object Net.NetworkCredential('', $geheim)).Password
    $kopf = @{
        Authorization      = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("${token}:$klar"))
        'X-Requested-With' = 'XMLHttpRequest'
    }
    foreach ($pfad in "/public.php/dav/files/$token/", '/public.php/webdav/') {
        try {
            Invoke-WebRequest ($server + $pfad) -Headers $kopf -OutFile $datei -UseBasicParsing
            if ((Get-Content -LiteralPath $datei -TotalCount 1) -like '# RevIng Laptop-Einrichtung*') { $fertig = $true; break }
        } catch { $fehler = $_.Exception.Message }
    }
    if (-not $fertig) { Write-Host "Hat nicht geklappt, Passwort falsch? $fehler" -ForegroundColor Yellow }
}
$klar = $null; $kopf = $null
if ($fertig) { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $datei }
Remove-Item -LiteralPath $datei -Force -ErrorAction SilentlyContinue
