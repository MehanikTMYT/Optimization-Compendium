# collect.ps1 -Profile G -Scene signs  : copies the newest PresentMon CSV into .\results\<profile>-<scene>-<n>.csv
param([string]$Profile, [string]$Scene)
$src = Get-ChildItem "$env:USERPROFILE\Documents\PresentMon\Captures\*.csv" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
New-Item -ItemType Directory -Force -Path .\results | Out-Null
$n = (Get-ChildItem ".\results\$Profile-$Scene-*.csv" -ErrorAction SilentlyContinue).Count + 1
Copy-Item $src.FullName ".\results\$Profile-$Scene-$n.csv"; Write-Host "saved results\$Profile-$Scene-$n.csv"
