$_IsRedirected = [Console]::IsInputRedirected -or [Console]::IsOutputRedirected
$_IsSshNoTty = $env:SSH_CLIENT -and (-not $env:SSH_TTY)
$_HasNoRawUI = $null -eq $Host.UI.RawUI

$_NoTTY = $_IsRedirected -or $_IsSshNoTty -or $_HasNoRawUI;
if ($_NoTTY) {}
else {
	Import-Module $PSScriptRoot/profile.psm1
}
