$pdfPath = "C:/Users/kaker/.gemini/antigravity/brain/79982c38-eb9c-43af-a869-23e8fa1f99af/.user_uploaded/media_1794828723982_3f850567.pdf"
$bytes = [System.IO.File]::ReadAllBytes($pdfPath)
$streamBytes = [System.Text.Encoding]::ASCII.GetBytes("stream")
$endstreamBytes = [System.Text.Encoding]::ASCII.GetBytes("endstream")

function Find-Seq($data, $seq, $start) {
    for ($i = $start; $i -le ($data.Length - $seq.Length); $i++) {
        $match = $true
        for ($j = 0; $j -lt $seq.Length; $j++) {
            if ($data[$i + $j] -ne $seq[$j]) { $match = $false; break }
        }
        if ($match) { return $i }
    }
    return -1
}

$idx = 0
$pagesTokens = @()
while ($true) {
    $s = Find-Seq $bytes $streamBytes $idx
    if ($s -eq -1) { break }
    $e = Find-Seq $bytes $endstreamBytes ($s + 6)
    if ($e -eq -1) { break }
    
    $dataStart = $s + 6
    if ($bytes[$dataStart] -eq 13) { $dataStart++ }
    if ($bytes[$dataStart] -eq 10) { $dataStart++ }
    $dataEnd = $e
    if ($bytes[$dataEnd - 1] -eq 10) { $dataEnd-- }
    if ($bytes[$dataEnd - 1] -eq 13) { $dataEnd-- }
    $len = $dataEnd - $dataStart
    $sub = New-Object byte[] $len
    [System.Array]::Copy($bytes, $dataStart, $sub, 0, $len)

    try {
        $rawOffset = if ($sub[0] -eq 0x78) { 2 } else { 0 }
        $rawLen = if ($sub[0] -eq 0x78) { $len - 6 } else { $len }
        $ms = New-Object System.IO.MemoryStream($sub, $rawOffset, $rawLen)
        $ds = New-Object System.IO.Compression.DeflateStream($ms, [System.IO.Compression.CompressionMode]::Decompress)
        $out = New-Object System.IO.MemoryStream
        $ds.CopyTo($out)
        $decompBytes = $out.ToArray()
        $streamText = [System.Text.Encoding]::GetEncoding("shift-jis").GetString($decompBytes)

        $pageTokens = @()
        $pattern = '([0-9.-]+)\s+([0-9.-]+)\s+Td\s*\(([^)]*)\)\s*Tj'
        $matches = [regex]::Matches($streamText, $pattern)
        foreach ($m in $matches) {
            $x = [float]$m.Groups[1].Value
            $y = [float]$m.Groups[2].Value
            $str = $m.Groups[3].Value -replace '\\([()\\])', '$1'
            if ($str.Trim()) {
                $pageTokens += [PSCustomObject]@{ X = $x; Y = $y; Str = $str }
            }
        }
        if ($pageTokens.Count -gt 0) {
            $pagesTokens += ,$pageTokens
        }
    } catch {}

    $idx = $e + 9
}

Write-Output "Pages count: $($pagesTokens.Count)"

$allLines = @()
foreach ($tokens in $pagesTokens) {
    $rowsMap = @{}
    foreach ($tok in $tokens) {
        $matchedY = $null
        foreach ($k in $rowsMap.Keys) {
            if ([Math]::Abs($k - $tok.Y) -le 8) {
                $matchedY = $k
                break
            }
        }
        if ($matchedY -eq $null) {
            $matchedY = $tok.Y
            $rowsMap[$matchedY] = @()
        }
        $rowsMap[$matchedY] += $tok
    }

    $sortedY = $rowsMap.Keys | Sort-Object -Descending
    foreach ($yKey in $sortedY) {
        $rowItems = $rowsMap[$yKey] | Sort-Object { $_.X }
        $rowText = ($rowItems | ForEach-Object { $_.Str.Trim() }) -join " "
        if ($rowText) {
            $allLines += $rowText
        }
    }
}

Write-Output "Total Lines: $($allLines.Count)"
$allLines | Select-String "2026/09"
