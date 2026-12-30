function _split_scope {
    param([string] $scope)

    $parts = $scope.Split('.')
    for ($i = 0; $i -lt $parts.Length; $i++) {
        $parts[$i] = $parts[$i].Trim()
        if ([string]::IsNullOrEmpty($parts[$i])) {
            throw "invalid scope: '$scope'"
        }
    }
    return , $parts
}

function _enter_container {
    param(
        [System.Collections.IDictionary] $root,
        [string[]] $parts,
        [string] $scope
    )

    $cur = $root
    for ($i = 0; $i -lt ($parts.Length - 1); $i++) {
        $seg = $parts[$i]

        if (-not $cur.Contains($seg)) {
            $child = @{}
            $cur[$seg] = $child
            $cur = $child
            continue
        }

        $next = $cur[$seg]
        if ($next -is [System.Collections.IDictionary]) {
            $cur = $next
        }
        elseif ($next -is [System.Collections.IList]) {
            if ($next.Count -eq 0) {
                throw "scope conflict: array '$seg' is empty in '$scope'"
            }
            $last = $next[$next.Count - 1]
            if ($last -isnot [System.Collections.IDictionary]) {
                throw "scope conflict: last element of '$seg' is not an object in '$scope'"
            }
            $cur = $last
        }
        else {
            throw "scope conflict: '$seg' is not an object or array in '$scope'"
        }
    }

    return $cur
}

function _make {
    param(
        [hashtable] $dest,
        [string] $scope,
        [string] $kind
    )

    if ([string]::IsNullOrWhiteSpace($scope)) {
        throw "empty scope"
    }

    $parts = _split_scope $scope
    $parent = _enter_container -root $dest -parts $parts -scope $scope
    $leaf = $parts[$parts.Length - 1]

    if ($kind -eq "doc") {
        if (-not $parent.Contains($leaf)) {
            $parent[$leaf] = @{}
        }
        elseif ($parent[$leaf] -isnot [System.Collections.IDictionary]) {
            throw "scope conflict: '$scope' already exists and is not an object"
        }
    }
    elseif ($kind -eq "array") {
        if (-not $parent.Contains($leaf)) {
            $list = [System.Collections.Generic.List[object]]::new()
            $list.Add(@{})
            $parent[$leaf] = $list
        }
        elseif ($parent[$leaf] -is [System.Collections.IList]) {
            [void]$parent[$leaf].Add(@{})
        }
        else {
            throw "scope conflict: '$scope' already exists and is not an array"
        }
    }
    else {
        throw "unknown kind: '$kind'"
    }
}

function _insert {
    param(
        [hashtable] $dest,
        [string] $scope,
        [string] $kind,
        [string] $key,
        $val
    )

    if ([string]::IsNullOrEmpty($key)) {
        throw "empty key"
    }

    if ([string]::IsNullOrWhiteSpace($scope)) {
        $dest[$key] = $val
        return
    }

    $parts = _split_scope $scope
    $parent = _enter_container -root $dest -parts $parts -scope $scope
    $leaf = $parts[$parts.Length - 1]

    if ($kind -eq "doc") {
        if (-not $parent.Contains($leaf)) {
            $parent[$leaf] = @{}
        }
        elseif ($parent[$leaf] -isnot [System.Collections.IDictionary]) {
            throw "scope conflict: '$scope' is not an object"
        }
        $target = $parent[$leaf]
    }
    elseif ($kind -eq "array") {
        if (-not $parent.Contains($leaf)) {
            $list = [System.Collections.Generic.List[object]]::new()
            $list.Add(@{})
            $parent[$leaf] = $list
        }
        elseif ($parent[$leaf] -isnot [System.Collections.IList] -or $parent[$leaf].Count -eq 0) {
            throw "scope conflict: '$scope' is not a non-empty array"
        }
        $target = $parent[$leaf][$parent[$leaf].Count - 1]
        if ($target -isnot [System.Collections.IDictionary]) {
            throw "scope conflict: last element of '$scope' is not an object"
        }
    }
    else {
        throw "unknown kind: '$kind'"
    }

    $target[$key] = $val
}

function ConvertFrom-Ini {
    param(
        [string] $path
    )

    if ([string]::IsNullOrEmpty($path)) { throw "empty path" }

    $doc = @{}
    $kind = "doc";
    $scope = $null;
    $key = $null;
    $multilinetemp = $null;
    Get-Content -Path $path | ForEach-Object {
        if ($null -ne $multilinetemp) {
            $multilinetemp += "`n";
            $tel = $_.TrimEnd(); 
            if ($tel.EndsWith("`"`"`"")) {
                $multilinetemp += $tel;
                $val = $multilinetemp;
                $val = $val.Substring(3, $val.Length - 6);
                $multilinetemp = $null;
                _insert -dest $doc -scope $scope -kind $kind -key $key -val $val
            }
            else {
                $multilinetemp += $_;
            }
            return;
        }

        $line = $_.Trim()
        if ([string]::IsNullOrEmpty($line)) { return; }
        if ($line.StartsWith("#") -or $line.StartsWith(";")) { return; }

        if ($line.StartsWith("[[") -and $line.EndsWith(("]]"))) {
            $kind = "array"
            $scope = $line.Substring(2, $line.Length - 4).Trim();
            if (-not $scope) { throw "empty array section"; }
            _make -dest $doc -scope $scope -kind $kind
            return;
        }
        if ($line.StartsWith("[") -and $line.EndsWith(("]"))) {
            $kind = "doc"
            $scope = $line.Substring(1, $line.Length - 2).Trim();
            if (-not $scope) { throw "empty object section"; }
            _make -dest $doc -scope $scope -kind $kind
            return;
        }

        $idx = $line.IndexOf("=");
        if ($idx -lt 0) { throw "bad value line (missing '='): $line"; }
        $key = $line.Substring(0, $idx).Trim();
        if (-not $key) { throw "bad value line (empty key): $line"; }

        $val = $line.Substring($idx + 1).TrimStart();
        $trimedval = $val.Trim();

        if ($trimedval.StartsWith("`"`"`"")) {
            if (($trimedval.Length -ge 6) -and ($trimedval.EndsWith("`"`"`"")) ) {
                $val = $trimedval.Substring(3, $trimedval.Length - 6);
            }
            else {
                $multilinetemp = $val;
                return;
            }
        }
        else {
            switch ($trimedval) {
                { $_ -in "true", "yes", "on" } {
                    $val = $true;
                    break;
                }
                { $_ -in "false", "no", "off" } {
                    $val = $false
                    break;
                }
                { $_ -match "^-?\d+$" } {
                    try {
                        $val = [int]($_);
                    }
                    catch {
                        try {
                            $val = [long]($_);
                        }
                        catch {
                            $val = $_;
                        }
                    }
                    break
                }
                { $_ -match "^-?\d+\.\d+$" } {
                    try {
                        $val = [double]($_);
                    }
                    catch {
                        $val = $_;
                    }
                    break;
                }
                Default {
                    $val = $_;
                    break;
                }
            }
        }
        _insert -dest $doc -scope $scope -kind $kind -key $key -val $val
    }
    if ($null -ne $multilinetemp) { throw "unterminated multiline string for key '$key'" }
    return $doc
}

Export-ModuleMember -Function ConvertFrom-Ini
