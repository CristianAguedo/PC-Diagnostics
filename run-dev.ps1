$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$parts = @(
  'src\core\00-header.ps1',
  'src\core\10-config.ps1',
  'src\core\20-utils.ps1',
  'src\core\30-ui.ps1',
  'src\core\35-tui.ps1',
  'src\core\40-menu.ps1',
  'src\core\41-menu-tui.ps1',
  'src\core\50-model.ps1',
  'src\core\60-init.ps1',
  'src\modules\01-system.ps1',
  'src\modules\02-licenses.ps1',
  'src\modules\03-security.ps1',
  'src\modules\04-telemetry.ps1',
  'src\modules\05-hardware.ps1',
  'src\modules\06-drivers.ps1',
  'src\modules\07-storage.ps1',
  'src\modules\08-network.ps1',
  'src\modules\09-ports.ps1',
  'src\modules\10-processes.ps1',
  'src\modules\11-accounts.ps1',
  'src\modules\12-power.ps1',
  'src\modules\13-programs.ps1',
  'src\modules\14-events.ps1',
  'src\modules\15-persistence.ps1',
  'src\modules\16-deep.ps1',
  'src\core\80-scoring.ps1',
  'src\report\10-export.ps1',
  'src\report\20-html.ps1',
  'src\core\90-main.ps1',
  'src\core\99-entry.ps1'
)

$tmp = Join-Path $env:TEMP ("pc_diag_dev_" + [guid]::NewGuid().ToString('N') + ".ps1")
$sb = New-Object System.Text.StringBuilder
foreach ($part in $parts) {
  $p = Join-Path $root $part
  if (-not (Test-Path -LiteralPath $p)) { throw "Missing part: $part" }
  [void]$sb.Append((Get-Content -LiteralPath $p -Raw -Encoding UTF8).TrimEnd() + "`n")
}
[System.IO.File]::WriteAllText($tmp, $sb.ToString(), [System.Text.UTF8Encoding]::new($false))

try {
  & powershell -NoProfile -ExecutionPolicy Bypass -Sta -File $tmp
  exit $LASTEXITCODE
} finally {
  Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
}

