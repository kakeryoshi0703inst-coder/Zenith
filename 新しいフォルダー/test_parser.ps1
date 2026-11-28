$lines = Get-Content "C:/Users/kaker/.gemini/antigravity/scratch/page_split_lines.txt" -Encoding UTF8

function Normalize-Amount($raw) {
    if (-not $raw) { return 0 }
    $s = $raw -replace '[¥￥円,\s]', ''
    if ($s -match '^\d+\.\d{3}$') {
        $s = $s -replace '\.', ''
    }
    $n = 0
    if ([int]::TryParse($s, [ref]$n)) { return $n }
    return 0
}

$cleanItems = @()

foreach ($line in $lines) {
    $line = $line.Trim()
    if (-not $line -or $line.StartsWith("=== PAGE")) { continue }

    if ($line -match "お支払予定表|ご請求予定金額|お支払い後残高|残高推移|ご請求年月") {
        continue
    }

    if ($line -notmatch "\b(20\d{2})[./年-](\d{1,2})[./月-](\d{1,2})(?:日)?\b") {
        continue
    }

    if ($line -match "口座振替|お支払日|請求確定|ご請求金額|今回ご請求|前月残高|差引合計|合計金額|小計|総計|Page\s*\d+|ページ\s*\d+|会員様相談窓口|様\s*20\d{2}") {
        continue
    }

    $rawDate = $Matches[0]
    $dateParts = [regex]::Match($rawDate, "(\d{4})[./年-](\d{1,2})[./月-](\d{1,2})")
    $date = "{0}-{1:D2}-{2:D2}" -f [int]$dateParts.Groups[1].Value, [int]$dateParts.Groups[2].Value, [int]$dateParts.Groups[3].Value

    $rest = ($line -replace [regex]::Escape($rawDate), " ").Trim()
    $rest = $rest -replace '利用国\s*([A-Z]{2})', '$1'

    $merchant = ""
    if ($rest -match "^(.*?)(?:\s+(?:本人|家族|1\s*回払い|分割|リボ|ボーナス|$))") {
        $merchant = $Matches[1].Trim()
    }

    $merchant = $merchant -replace '(?:本人\*?|家族\*?|1\s*回払い|分割\s*\d+\s*回払い|\(\s*\d+\s*回目|ボーナス|リボ|一括)', ''
    $merchant = ($merchant -replace '^[0-9\s\-:.]+|[0-9\s\-:.]+$', '') -replace '\s+', ' '
    $merchant = $merchant.Trim()
    if ($merchant.Length -lt 2) { $merchant = "カード利用店舗" }

    $cleanRest = $rest -replace '(?:本人\*?|家族\*?|1\s*回払い|分割\s*\d+\s*回払い|\(\s*\d+\s*回目|ボーナス|リボ|一括)', ' '
    $numMatches = [regex]::Matches($cleanRest, '(?:^|\s)([¥￥]?\s*[\d]{1,3}(?:,\d{3})+|[¥￥]\s*\d+|\b\d{2,7}円?)(?:\s|$)')
    $nums = @()
    foreach ($nm in $numMatches) {
        $v = Normalize-Amount $nm.Groups[1].Value
        if ($v -gt 0) { $nums += $v }
    }

    $amount = 0
    if ($rest -match '分割|リボ') {
        if ($nums.Count -ge 2) {
            $amount = $nums[$nums.Count - 2]
        } elseif ($nums.Count -eq 1) {
            $amount = $nums[0]
        }
    } else {
        if ($nums.Count -gt 0) {
            $amount = $nums[0]
        }
    }

    if ($amount -gt 0) {
        $cleanItems += [PSCustomObject]@{
            Date = $date
            Merchant = $merchant
            Amount = $amount
        }
    }
}

Write-Output "Clean Extracted Items Count: $($cleanItems.Count)"
$cleanItems | Format-Table -AutoSize
