Import-Module $PSScriptRoot/crossutils.psm1

ensureenv "$HOME/.local/bin"
ensureenv "$HOME/.bin"

Set-Alias -Name ls -Value Get-ChildItem

function ll {
	Get-ChildItem -Force
}

Export-ModuleMember -Function ll
