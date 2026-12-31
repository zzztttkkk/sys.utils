Import-Module "$PSScriptRoot/config.psm1"

function gitswitchauth() {
	$auths = $Global:ProfileConfig.git.auths;
	if ($auths.Count -gt 0) {
		$name = gum filter $auths.Keys
		if ([string]::IsNullOrEmpty($name)) {
			Write-Warning "no name selected"
			return
		}
		$email = $auths[$name]
		if ([string]::IsNullOrEmpty($email)) {
			Write-Warning "no email selected"
			return
		}

		git config user.name $name
		git config user.email $email
	}
	else {
		Write-Warning "no auth info found"
	}
	if (confirm "Use proxy?") {
		git config http.proxy $Global:ProfileConfig.proxy
		git config https.proxy $Global:ProfileConfig.proxy
	}
	else {
		git config --unset http.proxy
		git config --unset https.proxy
	}
}

Export-ModuleMember -Function gitswitchauth

function gs() {
	git status
	git submodule foreach --recursive "git status"
}

Export-ModuleMember -Function gs

function cz() {
	param (
		[switch]$offline = $false
	)

	function timediff {
		param (
			$NtpServer,
			$TotalTimeoutSec = 5
		)
		$ntpJob = {
			param([string]$server)
			$udpClient = $null
			try {
				$ntpData = New-Object byte[] 48
				$ntpData[0] = 0x1B

				$udpClient = New-Object System.Net.Sockets.UdpClient($server, 123)
				$udpClient.Client.ReceiveTimeout = 2000

				$startTime = Get-Date
				$null = $udpClient.Send($ntpData, $ntpData.Length)

				$remoteIpEndPoint = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
				$receiveData = $udpClient.Receive([ref]$remoteIpEndPoint)
				$endTime = Get-Date

				$intPart = [bitconverter]::ToUInt32($receiveData[43..40], 0)
				$ntpDateTime = (New-Object DateTime(1900, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)).AddSeconds($intPart)

				$localTimeUtc = $startTime.ToUniversalTime().AddTicks(($endTime.Ticks - $startTime.Ticks) / 2)
				$diff = ($ntpDateTime - $localTimeUtc).TotalSeconds

				return [math]::Abs([math]::Round($diff, 4))
			}
			catch {
				return 10000
			}
			finally {
				if ($null -ne $udpClient) { $udpClient.Close() }
			}
		}

		$job = Start-Job -ScriptBlock $ntpJob -ArgumentList $NtpServer
		try {
			Wait-Job -Job $job -Timeout $TotalTimeoutSec | Out-Null
			if ($job.State -eq 'Completed') {
				$tdiff = Receive-Job -Job $job
			}
			else {
				$tdiff = 10000
			}
		}
		finally {
			Remove-Job -Job $job -Force
		}

		if ($null -eq $tdiff) { $tdiff = 10000 }
		return [double]$tdiff
	}

	if (-not $Global:ProfileConfig.feats.gitcommitchecktime) {
		$offline = $true
	}

	if (-not $offline) {
		$ntpPool = @(
			'time-macos.apple.com',
			'ntp.aliyun.com',
			'ntp.tencent.com'
		)
		$server = $ntpPool | Get-Random -Count 1
		$tdiff = timediff -NtpServer $server
		if ($tdiff -ge 60) {
			Write-Output "System Time Diff With Internet Or Offline; $($server)"
			return;
		}
	}

	[string[]] $allctypes = @(
		"🚧 WIP", "✨ Feat", "🎨 Style",
		"🐛 Bugfix", "🛠 Refactor",
		"📚 Doc", "🧪 Test", "🎉 Release", "🌐 I18n",
		"⚡️ Perf", "🗑 Reverts", "🧹 Chore", "⚙️ Ci"
	)
	$ctype = gum filter $allctypes
	if ($null -eq $ctype) {
		return
	}

	$scope = read-host -Prompt "Scope"
	$scope = $scope.trim()

	$summary = ""
	do {
		$summary = read-host -Prompt "Summary"
		$summary = $summary.trim()
	} while ( $summary.Length -lt 2 )

	$_cl = 0;
	$content = "";
	$_el = 0;
	while (1) {
		if ($_cl -eq 0) {
			$line = read-host -Prompt "Content"
		}
		else {
			$line = read-host
		}
		if ($line.trim() -eq "") {
			$_el = $_el + 1;
			if ($_el -eq 2) {
				break;
			}
		}
		else {
			$_el = 0;
		}
		$content = $content + $line + "`n"
		$_cl = $_cl + 1
	}

	$content = $content.trim();

	git add -A
	if (!$scope) {
		$scope = "/"
	}
	$title = "[" + $ctype + "] (" + $scope + "): $summary"
	if ($content -eq "") {
		git commit -m $title
	}
	else {
		git commit -m $title -m $content
	}
}

Export-ModuleMember -Function cz

function difflines {
	$out = git diff HEAD --numstat 2>$null
	if ($LASTEXITCODE -ne 0) {
		throw "git diff failed"
	}
	if ([string]::IsNullOrEmpty($out)) {
		return 0
	}
	$out = $out.trim()
	if ([string]::IsNullOrEmpty($out)) {
		return 0
	}
	$tlc = 0
	$out -split "`n" | ForEach-Object {
		if ($_ -match '^(\d+)\s+(\d+)\s+') {
			$tlc += [int]$Matches[1] + [int]$Matches[2]
		}
	}
	return $tlc
}

function grh() {
	param (
		[switch]$dryrun,
		[alias("l")]
		[int]$threshold = 50
	)
	$tlc = difflines
	if ($tlc -ge $threshold) {
		Write-Host "⚠️  changed lines >= $threshold" -ForegroundColor Yellow
		$c = Read-Host "ensure continue ? (n/y)"
		if ($c -ne "y") { return }
	}
	if ($dryrun) {
		Write-Host "dryrun, no action taken. lines: $tlc" -ForegroundColor Green
		return;
	}
	git reset --hard
}

Export-ModuleMember -Function grh

function pulla() {
	$branch = &git rev-parse --abbrev-ref HEAD
	git pull origin $branch
	git submodule foreach --recursive "pwsh -Command pulla"
}

Export-ModuleMember -Function pulla

function pushc() {
	$branch = &git rev-parse --abbrev-ref HEAD
	git push origin $branch
	glch
}

Export-ModuleMember -Function pushc

function mergefrom() {
	param (
		[string]$target
	)
	if ($target -eq "") {
		return
	}

	$branch = &git rev-parse --abbrev-ref HEAD
	if ($target -eq $branch) {
		Write-Host "----------------same branch----------------" -ForegroundColor Yellow
		return
	}

	if (!(worktreeclean)) {
		Write-Output "Working tree is not clean, please commit or stash your changes."
		return
	}

	if (confirm ">>>>>>>>>>>>>>>>> Merge from $target to $branch ? <<<<<<<<<<<<<<<<<<<<") {
		git fetch origin $target
		if ($LASTEXITCODE -ne 0) {
			throw "fetch failed"
		}
		git merge origin/$target
	}
}

Export-ModuleMember -Function mergefrom

# git last commit hash
function glch() {
	param (
		[switch] $long
	)
	if ( $long ) {
		git rev-parse HEAD
	}
	else {
		git rev-parse --short HEAD
	}
}

Export-ModuleMember -Function glch

function worktreeclean() {
	$status = git status --porcelain
	if ($LASTEXITCODE -ne 0) { return $false }
	return [string]::IsNullOrWhiteSpace($status)
}

function mktag() {
	param (
		[string] $tag
	)

	if ([string]::IsNullOrWhiteSpace($tag)) {
		$tag = "$(gum input --placeholder="tag name")".Trim()
	}
	if ([string]::IsNullOrWhiteSpace($tag)) {
		Write-Output "empty tag name, canceled"
		return
	}

	if ( !(worktreeclean) ) {
		gum confirm "Working tree is not clean, should make a commit?" --default="no" && cz
	}
	if ( !(worktreeclean) ) {
		Write-Output "working tree is not clean, canceled"
		return
	}

	$summary = gum input --placeholder="tag summary"
	$summary = $summary.trim()
	if ([string]::IsNullOrWhiteSpace($summary)) {
		Write-Output "empty tag summary, canceled"
		return
	}

	git tag -a $tag -m $summary
	git push origin $tag
}

Export-ModuleMember -Function mktag

function deltag() {
	param (
		[string] $tag
	)
	if ($tag -eq "") {
		$tag = git tag -l | gum filter
	}
	if ([string]::IsNullOrWhiteSpace($tag)) {
		Write-Output "empty tag name, canceled"
		return
	}
	git tag -d $tag
	if ($LASTEXITCODE -ne 0) {
		throw "tag failed"
	}
	git push origin --delete $tag
}

Export-ModuleMember -Function deltag

