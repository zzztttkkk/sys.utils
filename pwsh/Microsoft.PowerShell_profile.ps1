$script:notty = ($env:SSH_CLIENT -and (-not $env:SSH_TTY)) -or ($null -eq $Host.UI.RawUI);

if ($notty -or $env:__EXEC_GUARDS_354Dh6YNpCwa) {}
else {
	$env:__EXEC_GUARDS_354Dh6YNpCwa = "TRUE"
	. $PSScriptRoot/profile.ps1
}
