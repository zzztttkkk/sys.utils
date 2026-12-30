Import-Module $PSScriptRoot/crossutils.psm1

ensurepath "$HOME/.local/bin"
ensurepath "$HOME/.bin"

Set-Alias -Name ls -Value Get-ChildItem
Export-ModuleMember -Alias ls

function ll {
	Get-ChildItem -Force
}

Export-ModuleMember -Function ll
