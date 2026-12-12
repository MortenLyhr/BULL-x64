# Windows: stops if BULL's core lacks a function the stock core exports, except those in
# tools/not-exported.txt (functions the engine never calls). tools/package.sh does the same on
# macOS and Linux.
#   tools\compare-exports.ps1 -Stock <stock CvGameCoreDLL-x64.dll> -Bull <BULL's>
param([Parameter(Mandatory = $true)][string]$Stock, [Parameter(Mandatory = $true)][string]$Bull)
$ErrorActionPreference = "Stop"
function Get-Exports($dll) {
	$names = New-Object System.Collections.Generic.HashSet[string]
	foreach ($line in & dumpbin.exe /nologo /exports $dll) {
		if ($line -match '^\s+\d+\s+[0-9A-Fa-f]+\s+(?:[0-9A-Fa-f]{8}\s+)?(\S+)') { [void]$names.Add($Matches[1]) }
	}
	if ($names.Count -eq 0) { throw "no exports read from $dll" }
	return $names
}
# "CvPlot::getBuildTurnsLeft(...)" allows every "?getBuildTurnsLeft@CvPlot@@..." (MSVC's names)
$allowed = Get-Content "$PSScriptRoot\not-exported.txt" | Where-Object { $_ -and -not $_.StartsWith('#') } | ForEach-Object {
	$parts = $_.Split('(')[0].Split('::', [StringSplitOptions]::RemoveEmptyEntries)
	$classes = $parts[0..($parts.Count - 2)]; [array]::Reverse($classes)	# (MSVC names the innermost class first)
	'?' + $parts[-1] + '@' + ($classes -join '@') + '@@'
}
$bullNames = Get-Exports $Bull
$missing = Get-Exports $Stock | Where-Object { -not $bullNames.Contains($_) } | Where-Object {
	$name = $_; -not ($allowed | Where-Object { $name.StartsWith($_) })
}
if ($missing) {
	Write-Host "BULL's core lacks game-core functions the stock core exports:"
	$missing | ForEach-Object { Write-Host "  $_" }
	exit 1
}
Write-Host "BULL's core exports every game-core function the stock core does ($($bullNames.Count) names)."
