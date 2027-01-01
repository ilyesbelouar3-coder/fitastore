# embed_images.ps1 — PowerShell alternative to embed_images.py
#
# Run from PowerShell (no admin needed):
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Adem\AppData\Local\Claude-3p\local-agent-mode-sessions\105fb540\00000000\03ebedd0\outputs\embed_images.ps1"
#
# It replaces the two image placeholders in index.html with base64 data URIs,
# keeps the file UTF-8 (with BOM if it had one), and verifies the result.
# The base64 data is never printed.

$ErrorActionPreference = "Stop"

$htmlPath = "C:\Users\Adem\AppData\Local\Claude-3p\local-agent-mode-sessions\105fb540\00000000\03ebedd0\outputs\index.html"
$img1Path = "C:\Users\Adem\AppData\Local\Claude-3p\local-agent-mode-sessions\105fb540\00000000\03ebedd0\uploads\dbs roman.jpg"
$img2Path = "C:\Users\Adem\AppData\Local\Claude-3p\local-agent-mode-sessions\105fb540\00000000\03ebedd0\uploads\hjr l39.jpg"

foreach ($p in @($htmlPath, $img1Path, $img2Path)) {
    if (-not (Test-Path -LiteralPath $p)) { throw "File not found: $p" }
}

$oldSize   = (Get-Item -LiteralPath $htmlPath).Length
$rawBytes  = [System.IO.File]::ReadAllBytes($htmlPath)
$hasBom    = ($rawBytes.Length -ge 3 -and $rawBytes[0] -eq 0xEF -and $rawBytes[1] -eq 0xBB -and $rawBytes[2] -eq 0xBF)
$html      = [System.Text.Encoding]::UTF8.GetString($rawBytes)
if ($hasBom) { $html = $html.Substring(1) }

function Convert-ToDataUri([string]$path) {
    $b64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($path))
    return "data:image/jpeg;base64," + $b64
}

$uri1 = Convert-ToDataUri $img1Path
$uri2 = Convert-ToDataUri $img2Path

$c1 = ([regex]::Matches($html, [regex]::Escape("images/dbs-roman.jpg"))).Count
$c2 = ([regex]::Matches($html, [regex]::Escape("images/hjr-l39.jpg"))).Count

$html = $html.Replace("images/dbs-roman.jpg", $uri1)
$html = $html.Replace("images/hjr-l39.jpg", $uri2)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$outBytes  = $utf8NoBom.GetBytes($html)
if ($hasBom) {
    $bom = [byte[]](0xEF, 0xBB, 0xBF)
    $outBytes = $bom + $outBytes
}
[System.IO.File]::WriteAllBytes($htmlPath, $outBytes)

# Verification
$newSize = (Get-Item -LiteralPath $htmlPath).Length
$text    = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($htmlPath))

Write-Host ""
Write-Host "VERIFICATION"
Write-Host "  BOM preserved : $hasBom"
Write-Host "  old size      : $oldSize bytes"
Write-Host "  new size      : $newSize bytes"
Write-Host "  increase      : $($newSize - $oldSize) bytes"
Write-Host "  dbs placeholder replaced : $c1"
Write-Host "  hjr placeholder replaced : $c2"
Write-Host "  placeholders left        : $(([regex]::Matches($text, 'images/dbs-roman\.jpg|images/hjr-l39\.jpg')).Count)"
Write-Host "  data URIs present        : $(([regex]::Matches($text, 'data:image/jpeg;base64,')).Count) (expected 4)"
Write-Host "  Arabic text intact       : $($text.Contains('دبس قصب السكر') -and $text.Contains('أحجار اللعق المعدنية'))"
