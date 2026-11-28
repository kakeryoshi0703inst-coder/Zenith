$pdfPath = "C:/Users/kaker/.gemini/antigravity/brain/79982c38-eb9c-43af-a869-23e8fa1f99af/.user_uploaded/media_1794828723982_3f850567.pdf"
$bytes = [System.IO.File]::ReadAllBytes($pdfPath)
Write-Output "PDF byte length: $($bytes.Length)"

# Let's inspect streams in the PDF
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
$streamIdx = 0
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
    $streamIdx++

    # Try deflate
    $sub = New-Object byte[] $len
    [System.Array]::Copy($bytes, $dataStart, $sub, 0, $len)

    try {
        # zlib header is 0x78
        $rawOffset = if ($sub[0] -eq 0x78) { 2 } else { 0 }
        $rawLen = if ($sub[0] -eq 0x78) { $len - 6 } else { $len }
        $ms = New-Object System.IO.MemoryStream($sub, $rawOffset, $rawLen)
        $ds = New-Object System.IO.Compression.DeflateStream($ms, [System.IO.Compression.CompressionMode]::Decompress)
        $out = New-Object System.IO.MemoryStream
        $ds.CopyTo($out)
        $decompBytes = $out.ToArray()
        $text = [System.Text.Encoding]::GetEncoding("shift-jis").GetString($decompBytes)
        if ($text -match "2026") {
            Write-Output "Stream $streamIdx has text match for '2026' (len: $($decompBytes.Length))"
            $lines = $text -split "`r?`n"
            foreach ($line in $lines) {
                if ($line -match "2026|APPLE|AMAZON|Suica|X CORP|楽天") {
                    Write-Output "   MATCH: $line"
                }
            }
        }
    } catch {
        # Not a deflate stream or error
    }

    $idx = $e + 9
}
