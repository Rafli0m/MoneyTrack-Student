export const RETRO_COLORS = ['#4A90D9', '#FFD93D', '#E74C3C', '#27AE60', '#FF8C42', '#8B5CF6'];

export const formatRupiah = (value) =>
  new Intl.NumberFormat('id-ID', {
    style: 'currency',
    currency: 'IDR',
    minimumFractionDigits: 0,
  }).format(value ?? 0);

export const formatShort = (value) => {
  const num = Number(value ?? 0);
  if (num >= 1000000) return `${(num / 1000000).toFixed(1)}M`;
  if (num >= 1000) return `${(num / 1000).toFixed(0)}K`;
  return `${num}`;
};

export const getCategoryIcon = (name) => {
  const cleanName = (name || '').toLowerCase().trim();
  if (cleanName.includes('tabung') || cleanName.includes('saving')) return '/images/piggy.png';
  if (cleanName.includes('belanja') || cleanName.includes('shop')) return '/images/categories/shopping.png';
  if (cleanName.includes('hiburan') || cleanName.includes('entertainment') || cleanName.includes('main') || cleanName.includes('game')) return '/images/categories/entertainment.png';
  if (cleanName.includes('sehat') || cleanName.includes('kesehatan') || cleanName.includes('obat') || cleanName.includes('medical') || cleanName.includes('health')) return '/images/categories/health.png';
  if (cleanName.includes('makan') || cleanName.includes('food') || cleanName.includes('minum')) return '/images/categories/food.png';
  if (cleanName.includes('didik') || cleanName.includes('sekolah') || cleanName.includes('kuliah') || cleanName.includes('buku') || cleanName.includes('education')) return '/images/categories/education.png';
  if (cleanName.includes('tagihan') || cleanName.includes('bill') || cleanName.includes('listrik') || cleanName.includes('air') || cleanName.includes('pulsa') || cleanName.includes('telepon') || cleanName.includes('internet')) return '/images/categories/bills.png';
  if (cleanName.includes('trans') || cleanName.includes('jalan') || cleanName.includes('ojek') || cleanName.includes('bus') || cleanName.includes('mobil') || cleanName.includes('motor') || cleanName.includes('transport')) return '/images/categories/transport.png';
  return '/images/categories/others.png';
};

export const stripEmojis = (text) => {
  if (!text) return '';
  return text
    .replace(/[\u2700-\u27BF]|[\uE000-\uF8FF]|\uD83C[\uDC00-\uDFFF]|\uD83D[\uDC00-\uDFFF]|[\u2011-\u26FF]|\uD83E[\uDC00-\uDFFF]/g, '')
    .trim();
};
