$content = Get-Content "C:/Users/kaker/.gemini/antigravity/scratch/zenith-money/app.js" -Raw
$openBraces = ($content.ToCharArray() | Where-Object { $_ -eq [char]'{' }).Count
$closeBraces = ($content.ToCharArray() | Where-Object { $_ -eq [char]'}' }).Count
$openParens = ($content.ToCharArray() | Where-Object { $_ -eq [char]'(' }).Count
$closeParens = ($content.ToCharArray() | Where-Object { $_ -eq [char]')' }).Count
$openBrackets = ($content.ToCharArray() | Where-Object { $_ -eq [char]'[' }).Count
$closeBrackets = ($content.ToCharArray() | Where-Object { $_ -eq [char]']' }).Count

Write-Output "Braces: $openBraces open, $closeBraces close"
Write-Output "Parens: $openParens open, $closeParens close"
Write-Output "Brackets: $openBrackets open, $closeBrackets close"
