function Test-NormalizeAmount($text) {
    # 12 000 -> 12000, 3. 300 -> 3300
    $clean = $text -replace '(\d{1,3})\s+(\d{3})(?!\d)', '$1$2'
    $clean = $clean -replace '(\d{1,3})\s*[\.]\s*(\d{3})(?!\d)', '$1$2'
    
    $nums = @()
    $matches = [regex]::Matches($clean, '(?:^|[\s¥￥])([0-9]{1,3}(?:,[0-9]{3})+|[0-9]{2,7})(?=[\s円¥￥-]|$|\))')
    foreach ($m in $matches) {
        $v = 0
        $str = $m.Groups[1].Value -replace ',', ''
        if ([int]::TryParse($str, [ref]$v) -and $v -gt 0) {
            $nums += $v
        }
    }
    return $nums
}

Write-Output "Test 1: '550 0 550 550 550 0' -> $(Test-NormalizeAmount '550 0 550 550 550 0')"
Write-Output "Test 2: '12 000 0 12,000' -> $(Test-NormalizeAmount '12 000 0 12,000')"
Write-Output "Test 3: '3. 300 0 3 . 300' -> $(Test-NormalizeAmount '3. 300 0 3 . 300')"
Write-Output "Test 4: '- 0 3,459 1,729 1,729 0' -> $(Test-NormalizeAmount '- 0 3,459 1,729 1,729 0')"
Write-Output "Test 5: '- 40,800 290,800 12,116 12,116 145,392' -> $(Test-NormalizeAmount '- 40,800 290,800 12,116 12,116 145,392')"
