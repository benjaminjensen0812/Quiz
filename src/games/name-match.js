const displayNames = new Intl.DisplayNames(['da'], { type: 'region' });
export function countryLabel(country) {
  return ['COG', 'COD'].includes(country.code) ? country.aliases[0] : displayNames.of(country.iso) || country.aliases[0];
}

function normalize(value) {
  return value.toLocaleLowerCase('da').normalize('NFKD').replace(/[\u0300-\u036f]/g, '').replace(/æ/g, 'ae').replace(/ø/g, 'oe').replace(/å/g, 'aa').replace(/[^a-z0-9]/g, '');
}
function distance(a, b) {
  const rows = Array.from({ length: a.length + 1 }, () => Array(b.length + 1).fill(0));
  for (let i=0;i<=a.length;i++) rows[i][0]=i;
  for (let j=0;j<=b.length;j++) rows[0][j]=j;
  for (let i=1;i<=a.length;i++) for (let j=1;j<=b.length;j++) {
    rows[i][j]=Math.min(rows[i-1][j]+1,rows[i][j-1]+1,rows[i-1][j-1]+(a[i-1]===b[j-1]?0:1));
    if (i>1 && j>1 && a[i-1]===b[j-2] && a[i-2]===b[j-1]) rows[i][j]=Math.min(rows[i][j],rows[i-2][j-2]+1);
  }
  return rows[a.length][b.length];
}
export function matchName(entries, value) {
  const input = normalize(value); if (!input) return null;
  const exact = entries.filter(c => [c.name, ...c.aliases].some(name => normalize(name)===input));
  if (exact.length===1) return exact[0];
  if (exact.length || input.length<5) return null;
  const similar = entries.filter(c => [c.name,...c.aliases].some(name => distance(normalize(name),input)===1));
  return similar.length===1 ? similar[0] : null;
}
