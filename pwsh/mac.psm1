Set-Alias -Name ls -Value Get-ChildItem

Export-ModuleMember -Alias ls

function ll {
	Get-ChildItem -Force
}

Export-ModuleMember -Function ll
