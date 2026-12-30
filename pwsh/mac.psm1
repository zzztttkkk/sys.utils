Set-Alias -Name ls -Value Get-ChildItem

function ll {
	Get-ChildItem -Force
}

Export-ModuleMember -Function ll
