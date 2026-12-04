# Logix Clipboard installer. Usage:
#   powershell -ExecutionPolicy ByPass -c "irm https://raw.githubusercontent.com/zwood16/logix-clipboard/main/install.ps1 | iex"
# Env: LOGIX_CLIPBOARD_REF (branch/tag, default main), LOGIX_CLIPBOARD_SOURCE (local dir, skips download).
& {
    $ErrorActionPreference = 'Stop'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $ref = if ($env:LOGIX_CLIPBOARD_REF) { $env:LOGIX_CLIPBOARD_REF } else { 'main' }
    $baseUrl = "https://raw.githubusercontent.com/zwood16/logix-clipboard/$ref"
    $files = @('LogixClipboard.ps1', 'LogixClipboard.cs')
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('logix-clipboard-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        foreach ($f in $files) {
            $dest = Join-Path $tmp $f
            if ($env:LOGIX_CLIPBOARD_SOURCE) {
                Copy-Item -LiteralPath (Join-Path $env:LOGIX_CLIPBOARD_SOURCE $f) -Destination $dest -Force
            } else {
                Invoke-WebRequest -UseBasicParsing -Uri "$baseUrl/$f" -OutFile $dest
            }
        }
        $psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        & $psExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tmp 'LogixClipboard.ps1') -Install
        if ($LASTEXITCODE -ne 0) { throw "Install failed (exit code $LASTEXITCODE)" }
        Write-Host ''
        Write-Host ('To uninstall: powershell -ExecutionPolicy Bypass -File "' + $env:LOCALAPPDATA + '\LogixClipboard\LogixClipboard.ps1" -Uninstall')
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
