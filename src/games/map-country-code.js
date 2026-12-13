// Natural Earth uses these two map IDs in place of ISO alpha-3.
export function mapCountryCode(code) {
  if (code === 'SSD') return 'SDS';
  if (code === 'PSE') return 'PSX';
  return code;
}
