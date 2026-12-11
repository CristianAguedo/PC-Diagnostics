$m = [pscustomobject]@{Enabled=$false}
function f { $m.Enabled = $true; return 'OK' }
$r = @(f)
"COUNT=$($r.Count)"
$r | ForEach-Object { "[$($_.GetType().Name)] $_" }
