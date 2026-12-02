$amp1 = '&'
$amp2 = '&'
Write-Host "amp1: '$amp1' Length: $($amp1.Length)"
Write-Host "amp2: '$amp2' Length: $($amp2.Length)"
Write-Host "amp1 chars:" 
$amp1.ToCharArray() | ForEach-Object { Write-Host "  $('{0:X4}' -f [int]$_)" }
Write-Host "amp2 chars:"
$amp2.ToCharArray() | ForEach-Object { Write-Host "  $('{0:X4}' -f [int]$_)" }

$test = 'Rukiyah & Dzikir'
Write-Host "Test: $test"
$replaced = $test.Replace($amp1, $amp2)
Write-Host "Replaced: $replaced"
$replaced.ToCharArray() | ForEach-Object { Write-Host "  $('{0:X4}' -f [int]$_)" }