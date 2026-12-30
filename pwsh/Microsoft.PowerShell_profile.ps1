$_IsRedirected = [Console]::IsInputRedirected -or [Console]::IsOutputRedirected
$_IsSshNoTty = $env:SSH_CLIENT -and (-not $env:SSH_TTY)
$_HasNoRawUI = $null -eq $Host.UI.RawUI

$_CliArgs = [Environment]::GetCommandLineArgs();
$_IsNonInteractiveArg = $false
$_HasNoExit = $false
$_IsBatchMode = $false
for ($i = 1; $i -lt $_CliArgs.Length; $i++) {
	switch -Regex ($_CliArgs[$i]) {
		'^-(noni|noninteractive)$' { $_IsNonInteractiveArg = $true }
		'^-(noe|noexit)$' { $_HasNoExit = $true }
		'^-(c|command|cwa|commandwithargs|ec|encodedcommand|f|file)$' { $_IsBatchMode = $true }
	}
	if ($_IsBatchMode -or $_IsNonInteractiveArg) { break }
}
$_NoTTY = $_IsRedirected -or $_IsSshNoTty -or $_HasNoRawUI -or $_IsNonInteractiveArg -or $_HasNoExit -or $_IsBatchMode;
if ($_NoTTY) {}
else {
	Import-Module $PSScriptRoot/profile.psm1
}
