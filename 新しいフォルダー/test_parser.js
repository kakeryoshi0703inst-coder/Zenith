const fs = require('fs');

const lines = fs.readFileSync('C:/Users/kaker/.gemini/antigravity/scratch/page_split_lines.txt', 'utf8').split(/\r?\n/);

function normalizeDateString(raw) {
  if (!raw) return '';
  const m = raw.match(/(\d{4})[./年-](\d{1,2})[./月-](\d{1,2})/);
  if (m) {
    const y = m[1];
    const mo = m[2].padStart(2, '0');
    const d = m[3].padStart(2, '0');
    return `${y}-${mo}-${d}`;
  }
  return '';
}

function normalizeAmount(raw) {
  if (!raw) return 0;
  // Handle space or punctuation variations like "12 000" or "3. 300"
  let s = String(raw).replace(/[¥￥円,\s]/g, '');
  // If dot was used as thousands separator e.g. 3.300
  if (/^\d+\.\d{3}$/.test(s)) {
    s = s.replace('.', '');
  }
  const n = parseInt(s, 10);
  return isNaN(n) ? 0 : n;
}

const cleanItems = [];
let totalDetected = 0;

for (let i = 0; i < lines.length; i++) {
  const line = lines[i].trim();
  if (!line || line.startsWith('=== PAGE')) continue;

  // Stop/skip if schedule or projection table
  if (/お支払予定表|ご請求予定金額|お支払い後残高|残高推移|ご請求年月/i.test(line)) {
    continue;
  }

  // Strict Date check: YYYY/MM/DD with day component
  const dateMatch = line.match(/\b(20\d{2})[./年-](\d{1,2})[./月-](\d{1,2})(?:日)?\b/);
  if (!dateMatch) continue;

  // Skip summary headers
  if (/口座振替|お支払日|請求確定|ご請求金額|今回ご請求|前月残高|差引合計|合計金額|小計|総計|Page\s*\d+|ページ\s*\d+|会員様相談窓口|様\s*20\d{2}/i.test(line)) {
    continue;
  }

  const rawDate = dateMatch[0];
  const date = normalizeDateString(rawDate);
  let rest = line.replace(rawDate, ' ').trim();

  // Normalize "利用国 US" -> "US"
  rest = rest.replace(/利用国\s*([A-Z]{2})/g, '$1');

  // Extract merchant
  let merchant = '';
  const merchantMatch = rest.match(/^(.*?)(?:\s+(?:本人|家族|1\s*回払い|分割|リボ|ボーナス|$))/);
  if (merchantMatch && merchantMatch[1].trim().length >= 2) {
    merchant = merchantMatch[1].trim();
  } else {
    const parts = rest.split(/\s+/);
    const mParts = [];
    for (const p of parts) {
      if (/^[\d,¥￥]+$/.test(p) || /^(本人\*?|家族\*?|1\s*回払い|分割|リボ)$/.test(p)) break;
      mParts.push(p);
    }
    merchant = mParts.join(' ').trim();
  }

  // Clean merchant
  merchant = merchant
    .replace(/(?:本人\*?|家族\*?|1\s*回払い|分割\s*\d+\s*回払い|\(\s*\d+\s*回目|ボーナス|リボ|一括)/g, '')
    .replace(/^[0-9\s\-:.]+|[0-9\s\-:.]+$/g, '')
    .replace(/\s+/g, ' ')
    .trim();

  if (!merchant || merchant.length < 2) {
    merchant = 'カード利用店舗';
  }

  // Extract installment info
  let installment = '';
  const instMatch = rest.match(/(?:分割\s*(\d+)\s*回(?:払い)?\s*(?:\(\s*(\d+)\s*回目(?:\s*\))?)?|\(\s*(\d+)\s*回目\s*\)|(\d+)\s*回目|ボーナス|リボ)/);
  if (instMatch) {
    if (instMatch[1] && instMatch[2]) {
      installment = `分割${instMatch[1]}回(${instMatch[2]}回目)`;
    } else if (instMatch[2] || instMatch[3] || instMatch[4]) {
      const round = instMatch[2] || instMatch[3] || instMatch[4];
      installment = `${round}回目`;
    } else if (instMatch[0]) {
      installment = instMatch[0].trim();
    }
  }

  // Extract amount
  const cleanRest = rest.replace(/(?:本人\*?|家族\*?|1\s*回払い|分割\s*\d+\s*回払い|\(\s*\d+\s*回目|ボーナス|リボ|一括)/g, ' ');
  const numMatches = Array.from(cleanRest.matchAll(/(?:^|\s)([¥￥]?\s*[\d]{1,3}(?:,\d{3})+|[¥￥]\s*\d+|\b\d{2,7}円?)(?:\s|$)/g));
  const nonZeroNums = [];
  for (const nm of numMatches) {
    const val = normalizeAmount(nm[1]);
    if (val > 0) nonZeroNums.push(val);
  }

  let amount = 0;
  if (rest.includes('分割') || rest.includes('リボ')) {
    if (nonZeroNums.length >= 2) {
      amount = nonZeroNums[nonZeroNums.length - 2];
    } else if (nonZeroNums.length === 1) {
      amount = nonZeroNums[0];
    }
  } else {
    if (nonZeroNums.length > 0) {
      amount = nonZeroNums[0];
    }
  }

  if (amount <= 0) continue;
  totalDetected++;

  let displayMerchant = merchant;
  if (installment && !displayMerchant.includes(installment)) {
    displayMerchant += ` (${installment})`;
  }

  cleanItems.push({
    date,
    merchant: displayMerchant,
    amount,
    installment
  });
}

console.log('Total Detected:', totalDetected);
console.log('Extracted Items:');
console.table(cleanItems);
