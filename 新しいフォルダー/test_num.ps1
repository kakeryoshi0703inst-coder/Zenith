$line = "2026/08/04 AMAZON.CO.JP 本人 分割 2 回払い (2 回目 - 0 3,459 1,729 1,729 0"
$rawDate = "2026/08/04"
$rest = ($line -replace [regex]::Escape($rawDate), " ").Trim()
$cleanRest = $rest -replace '(?:本人\*?|家族\*?|1\s*回払い|分割\s*\d+\s*回払い|\(\s*\d+\s*回目|ボーナス|リボ|一括)', ' '
$numMatches = [regex]::Matches($cleanRest, '(?:^|\s)([¥￥]?\s*[\d]{1,3}(?:,\d{3})+|[¥￥]\s*\d+|\b\d{2,7}円?)(?:\s|$)')
$nums = @()
foreach ($nm in $numMatches) {
    Write-Output "Matched: $($nm.Groups[1].Value)"
}
