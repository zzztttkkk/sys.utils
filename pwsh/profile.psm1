$cfgmod = Import-Module $PSScriptRoot/config.psm1 -Global

Write-Host $cfgmod.ExportedVariables.Count

$ProfileConfig.load()

$OutputEncoding = [System.Console]::OutputEncoding = [System.Console]::InputEncoding = [System.Text.Encoding]::UTF8
$PSDefaultParameterValues['*:Encoding'] = 'utf8'

if (-not (Get-Command cls -ErrorAction Ignore)) {
	Set-Alias cls Clear-Host
}

Import-Module $PSScriptRoot/crossutils.psm1 -Global
Import-Module $PSScriptRoot/px.psm1 -Global
Import-Module $PSScriptRoot/env.psm1 -Global
Import-Module $PSScriptRoot/git.psm1 -Global
Import-Module $PSScriptRoot/ssh.psm1 -Global
Import-Module $PSScriptRoot/vscode.psm1 -Global
Import-Module $PSScriptRoot/go.psm1 -Global
Import-Module $PSScriptRoot/py.psm1 -Global
Import-Module $PSScriptRoot/llm.psm1 -Global
Import-Module $PSScriptRoot/s3.psm1 -Global
Import-Module $PSScriptRoot/aes.psm1 -Global
Import-Module $PSScriptRoot/http.psm1 -Global
Import-Module $PSScriptRoot/pn.psm1 -Global

Write-Host "xxxxxxxxxxx"

if ($IsWindows) {
	Import-Module $PSScriptRoot/windows.psm1 -Global
}
if ($IsLinux) {
	Import-Module $PSScriptRoot/linux.psm1 -Global
}
if ($IsMacOS) {
	Import-Module $PSScriptRoot/mac.psm1 -Global
}
if (Get-Command docker -ErrorAction SilentlyContinue) {
	Import-Module $PSScriptRoot/docker.psm1 -Global
}

function enablereadline {
	if (-not $Global:ProfileConfig.feats.readline) { return; }
	if ($null -eq $Host.UI.RawUI) { return; }
	if ($Host.UI.RawUI.WindowSize.Width -lt 50) { return; }
	if ($Host.UI.RawUI.WindowSize.Height -lt 5) { return; }

	ensure "PSReadLine"
	ensure "CompletionPredictor"

	Set-PSReadLineOption -Colors @{ "Selection" = "`e[7m" }
	Set-PSReadLineOption -PredictionSource HistoryAndPlugin
	Set-PSReadLineOption -PredictionViewStyle ListView
	Remove-PSReadLineKeyHandler -Key F2
	Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
}

function ensure {
	param (
		[String] $name
	)
	$info = Get-PSResource -Name $name -ErrorAction SilentlyContinue
	if ( $null -eq $info ) {
		Install-PSResource -Name $name -Scope CurrentUser
	}
	Import-Module -Name $name
}

enablereadline

function reloadrc {
	param (
		[switch] $force
	)

	$rc = "$HOME/.pwshrc.psm1"
	if (Test-Path -Path $rc) {
		Import-Module $rc -Force:$force.IsPresent
	}
}

Export-ModuleMember -Function reloadrc

function ep {
	param (
		[switch] $code = $false
	)
	$ep = $global:ProfileConfig.editor
	if ($code) {
		$ep = "code"
	}
	return $ep
}

function editrc {
	param (
		[switch] $code = $false
	)
	$epv = @{ code = $code }
	& $(ep @epv) "$HOME/.pwshrc.psm1"
	if ($code) { return; }
}

Export-ModuleMember -Function editrc

function editmycfg {
	param (
		[switch] $code = $false
	)
	$epv = @{ code = $code }
	& $(ep @epv) "$HOME/.pwsh.profile.json"
	if ($code) { return; }
	$Global:ProfileConfig.load();
}

Export-ModuleMember -Function editmycfg

reloadrc
