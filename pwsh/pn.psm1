function gen {
	param(
		[int32] $size = 4
	)

	$vowels = [string[]]@('a', 'e', 'i', 'o', 'u')

	$onsets = [string[]]@(
		'', 'b', 'c', 'd', 'f', 'g', 'h', 'j', 'k', 'l', 'm', 'n',
		'p', 'r', 's', 't', 'v', 'w', 'y', 'z',
		'bl', 'br', 'ch', 'cl', 'cr', 'dr', 'fl', 'fr',
		'gl', 'gr', 'pl', 'pr', 'sc', 'sh', 'sk', 'sl',
		'sm', 'sn', 'sp', 'st', 'sw', 'th', 'tr', 'tw'
	)

	$codas = [string[]]@(
		'', 'b', 'd', 'f', 'g', 'k', 'l', 'm', 'n', 'p', 'r', 's',
		't', 'v', 'z',
		'ch', 'ck', 'ft', 'ld', 'lf', 'lk', 'lm', 'lp',
		'lt', 'mp', 'nd', 'ng', 'nk', 'nt', 'rd', 'rk',
		'rm', 'rn', 'rp', 'rt', 'sh', 'sk', 'sp', 'st',
		'th'
	)

	$result = ''
	while ($result.Length -lt $size) {
		$remain = $size - $result.Length

		$validOnsets = $onsets.Where({ $_.Length -le ($remain - 1) })
		$onset = $validOnsets[(Get-Random -Maximum $validOnsets.Count)]

		$vowel = $vowels[(Get-Random -Maximum $vowels.Count)]

		$maxCoda = $remain - 1 - $onset.Length
		$validCodas = $codas.Where({ $_.Length -le $maxCoda })
		$coda = $validCodas[(Get-Random -Maximum $validCodas.Count)]

		$result += $onset + $vowel + $coda
	}
	return $result
}

function pn {
	param(
		[int32] $size = 4
	)

	while ($true) {
		$name = gen $size
		Write-Host -NoNewline ("`r" + (" " * 40) + "`r")
		Write-Host -NoNewline "$($name)? [y/n] " -ForegroundColor Yellow
		$key = [Console]::ReadKey($true)
		switch ($key.Key) {
			([ConsoleKey]::Y) {
				Write-Host
				Set-Clipboard -Value $name
				return $name
			}
			([ConsoleKey]::N) { 
				Write-Host
				return $null
			}
			Default {}
		}
	}
}

Export-ModuleMember -Function pn
