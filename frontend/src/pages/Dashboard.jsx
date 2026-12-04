import { useEffect, useState } from 'react';
import { Row, Col, Card, Table, Tag, Spin, Typography, Progress } from 'antd';
import {
  ArrowUpOutlined,
  ArrowDownOutlined,
  WalletOutlined,
  ArrowRightOutlined,
  CalendarOutlined,
} from '@ant-design/icons';
import {
  XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer,
  PieChart, Pie, Cell, BarChart, Bar, Legend,
} from 'recharts';
import dashboardService from '../services/dashboardService';
import dayjs from 'dayjs';
import { MascotSvg } from '../components/common/Illustrations';
import { useAuth } from '../context/AuthContext';

const { Title, Text } = Typography;

const formatRupiah = (value) => {
  return new Intl.NumberFormat('id-ID', {
    style: 'currency', currency: 'IDR', minimumFractionDigits: 0,
  }).format(value ?? 0);
};

const formatShort = (value) => {
  if (value >= 1000000) return `${(value / 1000000).toFixed(1)}M`;
  if (value >= 1000) return `${(value / 1000).toFixed(0)}K`;
  return value.toString();
};

const financialTips = [
  'Kurangi jajan kopi kekinian! Seduh kopi sendiri di kos hemat hingga Rp150.000/bulan.',
  'Gunakan kartu pelajar saat bepergian — nikmati berbagai diskon transportasi & tiket masuk!',
  'Terapkan aturan 50/30/20: 50% kebutuhan, 30% keinginan, dan 20% langsung sisihkan untuk tabungan.',
  'Sebelum checkout keranjang belanja, tanyakan: "Apakah barang ini benar-benar saya butuhkan?"',
  'Catat pengeluaran sekecil apa pun! Recehan yang tidak tercatat bisa menumpuk menjadi nominal besar.',
  'Setel target tabungan baru di menu Tabungan untuk memotivasimu menabung secara teratur.',
];

const RETRO_COLORS = ['#4A90D9', '#FFD93D', '#E74C3C', '#27AE60', '#FF8C42', '#8B5CF6'];

const getCategoryIcon = (name) => {
  const cleanName = (name || '').toLowerCase().trim();
  if (cleanName.includes('belanja') || cleanName.includes('shop')) return '/images/categories/shopping.png';
  if (cleanName.includes('hiburan') || cleanName.includes('entertainment') || cleanName.includes('main') || cleanName.includes('game')) return '/images/categories/entertainment.png';
  if (cleanName.includes('sehat') || cleanName.includes('kesehatan') || cleanName.includes('obat') || cleanName.includes('medical') || cleanName.includes('health')) return '/images/categories/health.png';
  if (cleanName.includes('makan') || cleanName.includes('food') || cleanName.includes('minum')) return '/images/categories/food.png';
  if (cleanName.includes('didik') || cleanName.includes('sekolah') || cleanName.includes('kuliah') || cleanName.includes('buku') || cleanName.includes('education')) return '/images/categories/education.png';
  if (cleanName.includes('tagihan') || cleanName.includes('bill') || cleanName.includes('listrik') || cleanName.includes('air') || cleanName.includes('pulsa') || cleanName.includes('telepon') || cleanName.includes('internet')) return '/images/categories/bills.png';
  if (cleanName.includes('trans') || cleanName.includes('jalan') || cleanName.includes('ojek') || cleanName.includes('bus') || cleanName.includes('mobil') || cleanName.includes('motor') || cleanName.includes('transport')) return '/images/categories/transport.png';
  return '/images/categories/others.png';
};

const stripEmojis = (text) => {
  if (!text) return '';
  return text.replace(/[\u2700-\u27BF]|[\uE000-\uF8FF]|\uD83C[\uDC00-\uDFFF]|\uD83D[\uDC00-\uDFFF]|[\u2011-\u26FF]|\uD83E[\uDC00-\uDFFF]/g, '').trim();
};

const Dashboard = () => {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [tip, setTip] = useState('');
  const [trendPeriod, setTrendPeriod] = useState('daily');
  const [chartLoading, setChartLoading] = useState(false);

  useEffect(() => {
    fetchDashboard('daily');
    setTip(financialTips[Math.floor(Math.random() * financialTips.length)]);
  }, []);

  const fetchDashboard = async (period = 'daily') => {
    try {
      const result = await dashboardService.getData({ trend: period });
      setData(result);
    } catch (err) {
      console.error('Failed to fetch dashboard:', err);
    } finally {
      setLoading(false);
    }
  };

  const handlePeriodChange = async (period) => {
    setTrendPeriod(period);
    setChartLoading(true);
    try {
      const result = await dashboardService.getData({ trend: period });
      setData(result);
    } catch (err) {
      console.error('Failed to fetch dashboard:', err);
    } finally {
      setChartLoading(false);
    }
  };

  if (loading) {
    return (
      <div style={{
        display: 'flex', flexDirection: 'column', alignItems: 'center',
        justifyContent: 'center', minHeight: '60vh', gap: 16,
      }}>
        <div style={{
          fontFamily: 'var(--font-pixel)', fontSize: 24,
          color: 'var(--text-primary)', textTransform: 'uppercase',
        }}>
          Loading Dashboard...
        </div>
        <div style={{
          fontFamily: 'var(--font-pixel)', fontSize: 20,
          color: 'var(--retro-blue)', animation: 'blink 1s step-end infinite',
        }}>
          ████████░░░░ ▌
        </div>
      </div>
    );
  }

  const currentMonth = dayjs().format('MMMM YYYY');
  const incomeTrend = data?.income_trend ?? 0;
  const expenseTrend = data?.expense_trend ?? 0;

  const budget = data?.monthly_budget || 0;
  const expense = data?.current_month_expense || 0;
  const remainingBudget = budget - expense;
  const budgetPercent = budget > 0 ? Math.min(100, Math.round((expense / budget) * 100)) : 0;
  const isOverBudget = expense > budget && budget > 0;

  const recentColumns = [
    {
      title: 'Transaksi',
      key: 'transaction',
      render: (_, record) => (
        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
          <div style={{
            width: 32, height: 32,
            border: '2px solid var(--retro-black)',
            background: record.tipe === 'income' ? '#E8F5E9' : '#FFF3E0',
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            padding: '2px',
          }}>
            <img 
              src={record.tipe === 'income' ? '/images/income.png' : '/images/expense.png'} 
              alt={record.tipe} 
              style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }} 
            />
          </div>
          <div>
            <Text strong style={{ fontSize: 13, display: 'block', color: 'var(--text-primary)' }}>
              {stripEmojis(record.keterangan || record.category?.nama_kategori || 'Transaksi')}
            </Text>
            <Text style={{ color: 'var(--text-muted)', fontSize: 11 }}>
              {stripEmojis(record.category?.nama_kategori) || '-'}
            </Text>
          </div>
        </div>
      ),
    },
    {
      title: 'Tanggal',
      dataIndex: 'tanggal',
      key: 'tanggal',
      render: (date) => (
        <Text style={{ color: 'var(--text-secondary)', fontSize: 12, fontFamily: 'var(--font)' }}>
          {dayjs(date).format('DD MMM YYYY')}
        </Text>
      ),
    },
    {
      title: 'Kategori',
      dataIndex: 'category',
      key: 'category',
      render: (cat) => cat ? (
        <Tag style={{
          background: cat.color ? `${cat.color}22` : 'var(--retro-gray-light)',
          color: cat.color || 'var(--text-primary)',
          fontWeight: 700,
        }}>
          {stripEmojis(cat.nama_kategori)}
        </Tag>
      ) : '-',
    },
    {
      title: 'Jumlah',
      dataIndex: 'nominal',
      key: 'nominal',
      align: 'right',
      render: (val, record) => (
        <span style={{
          color: record.tipe === 'income' ? 'var(--retro-green)' : 'var(--retro-red)',
          fontWeight: 700,
          fontFamily: 'var(--font)',
          fontSize: 13,
        }}>
          {record.tipe === 'income' ? '+' : '-'} {formatRupiah(val)}
        </span>
      ),
    },
  ];

  const retroTooltipStyle = {
    background: 'var(--retro-cream)',
    border: '2px solid var(--retro-black)',
    borderRadius: 0,
    fontFamily: 'var(--font)',
    color: 'var(--text-primary)',
    fontSize: 12,
    boxShadow: 'var(--shadow-raised-sm)',
  };

  return (
    <div className="anim-fade-up">
      {/* ── WELCOME HERO BANNER (Retro Window) ── */}
      <div className="hero-banner">
        <div className="hero-banner__titlebar">
          <span className="hero-banner__titlebar-text">📁 WELCOME.TXT</span>
          <div style={{ display: 'flex', gap: 4 }}>
            <div className="retro-titlebar__btn">_</div>
            <div className="retro-titlebar__btn">□</div>
            <div className="retro-titlebar__btn">×</div>
          </div>
        </div>
        <div className="hero-banner__content">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 20 }}>
            <div style={{ flex: 1 }}>
              <h1 style={{
                fontFamily: 'var(--font-pixel)', fontSize: 28,
                color: 'var(--retro-black)', marginBottom: 8,
                textTransform: 'uppercase',
              }}>
                Selamat Datang, {user?.name || 'Pengguna'}!
              </h1>
              <p style={{
                fontFamily: 'var(--font)', color: 'var(--text-secondary)',
                fontSize: 13, lineHeight: 1.6, maxWidth: 550, marginBottom: 14,
              }}>
                MoneyTrack siap membantumu mengelola keuangan dengan bijak. Selalu catat pengeluaranmu agar tabungan cepat terkumpul!
              </p>
              <div className="hero-badges">
                <div className="hero-badge">
                  <CalendarOutlined />
                  <span>Bulan: {currentMonth}</span>
                </div>
                <div className="hero-badge">
                  <span>Total Transaksi: {data?.transaction_count || 0}x</span>
                </div>
              </div>
            </div>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <MascotSvg width={100} height={100} style={{ animation: 'float 3s ease-in-out infinite' }} />
            </div>
          </div>
        </div>
      </div>

      {/* ── BUDGET ALERT ── */}
      {budget > 0 && (
        <div className="card anim-fade-up" style={{ marginBottom: 20, padding: '16px 20px' }}>
          <Row gutter={[16, 16]} align="middle">
            <Col xs={24} md={8}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <div style={{
                  width: 36, height: 36,
                  border: '2px solid var(--retro-black)',
                  background: isOverBudget ? '#FFE0E0' : 'var(--retro-blue-light)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontFamily: 'var(--font-pixel)',
                  fontSize: 20,
                  fontWeight: 'bold',
                }}>
                  {isOverBudget ? '!' : '★'}
                </div>
                <div>
                  <Text style={{ fontSize: 11, color: 'var(--text-muted)', display: 'block', fontFamily: 'var(--font)' }}>Anggaran Bulan Ini</Text>
                  <Text strong style={{ fontSize: 15, color: 'var(--text-primary)', fontFamily: 'var(--font-pixel)', fontSize: 20 }}>
                    {formatRupiah(budget)}
                  </Text>
                </div>
              </div>
            </Col>
            <Col xs={24} md={12}>
              <div>
                <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11, marginBottom: 4, fontFamily: 'var(--font)' }}>
                  <span style={{ color: 'var(--text-secondary)' }}>Terpakai: {formatRupiah(expense)}</span>
                  <span style={{
                    fontFamily: 'var(--font-pixel)',
                    fontSize: 18,
                    color: isOverBudget ? 'var(--retro-red)' : 'var(--retro-blue)',
                  }}>
                    {budgetPercent}%
                  </span>
                </div>
                <div className="progress-track">
                  <div
                    className="progress-fill"
                    style={{
                      width: `${budgetPercent}%`,
                      background: isOverBudget
                        ? 'repeating-linear-gradient(-45deg, var(--retro-red), var(--retro-red) 4px, var(--retro-red-light) 4px, var(--retro-red-light) 8px)'
                        : undefined,
                    }}
                  />
                </div>
              </div>
            </Col>
            <Col xs={24} md={4} style={{ textAlign: 'right' }}>
              <span className={`badge ${isOverBudget ? 'badge-danger' : 'badge-success'}`}>
                {isOverBudget ? '⚠ OVER!' : '✓ AMAN'}
              </span>
            </Col>
          </Row>
        </div>
      )}

      {/* ── STAT CARDS ── */}
      <Row gutter={[16, 16]}>
        {/* Income */}
        <Col xs={24} sm={12} lg={6}>
          <div className="stat-card anim-fade-up anim-d1">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
              <div>
                <div className="stat-card__label">Pemasukan Bulan Ini</div>
                <div className="stat-card__value" style={{ color: 'var(--retro-green)' }}>
                  {formatRupiah(data?.current_month_income)}
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginTop: 8, fontSize: 12, fontFamily: 'var(--font)' }}>
                  {incomeTrend > 0 ? (
                    <>
                      <ArrowUpOutlined style={{ color: 'var(--retro-green)' }} />
                      <span style={{ color: 'var(--retro-green)', fontWeight: 700 }}>+{incomeTrend}%</span>
                    </>
                  ) : incomeTrend < 0 ? (
                    <>
                      <ArrowDownOutlined style={{ color: 'var(--retro-red)' }} />
                      <span style={{ color: 'var(--retro-red)', fontWeight: 700 }}>{incomeTrend}%</span>
                    </>
                  ) : (
                    <>
                      <span style={{ color: 'var(--text-muted)', fontWeight: 700 }}>0%</span>
                    </>
                  )}
                  <span style={{ color: 'var(--text-muted)' }}>vs bulan lalu</span>
                </div>
              </div>
              <div className="stat-card__icon" style={{ background: '#E8F5E9', padding: '4px' }}>
                <img src="/images/income.png" alt="Income" style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }} />
              </div>
            </div>
          </div>
        </Col>

        {/* Expenses */}
        <Col xs={24} sm={12} lg={6}>
          <div className="stat-card anim-fade-up anim-d2">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
              <div>
                <div className="stat-card__label">Pengeluaran Bulan Ini</div>
                <div className="stat-card__value" style={{ color: 'var(--retro-red)' }}>
                  {formatRupiah(data?.current_month_expense)}
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginTop: 8, fontSize: 12, fontFamily: 'var(--font)' }}>
                  {expenseTrend > 0 ? (
                    <>
                      <ArrowUpOutlined style={{ color: 'var(--retro-red)' }} />
                      <span style={{ color: 'var(--retro-red)', fontWeight: 700 }}>+{expenseTrend}%</span>
                    </>
                  ) : expenseTrend < 0 ? (
                    <>
                      <ArrowDownOutlined style={{ color: 'var(--retro-green)' }} />
                      <span style={{ color: 'var(--retro-green)', fontWeight: 700 }}>{expenseTrend}%</span>
                    </>
                  ) : (
                    <>
                      <span style={{ color: 'var(--text-muted)', fontWeight: 700 }}>0%</span>
                    </>
                  )}
                  <span style={{ color: 'var(--text-muted)' }}>vs bulan lalu</span>
                </div>
              </div>
              <div className="stat-card__icon" style={{ background: '#FFF3E0', padding: '4px' }}>
                <img src="/images/expense.png" alt="Expense" style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }} />
              </div>
            </div>
          </div>
        </Col>

        {/* Remaining Budget */}
        <Col xs={24} sm={12} lg={6}>
          <div className="stat-card anim-fade-up anim-d3">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
              <div>
                <div className="stat-card__label">Sisa Anggaran</div>
                <div className="stat-card__value" style={{ color: 'var(--retro-orange)' }}>
                  {formatRupiah(remainingBudget)}
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginTop: 8, fontSize: 12, fontFamily: 'var(--font)' }}>
                  <WalletOutlined style={{ color: 'var(--retro-orange)' }} />
                  <span style={{ color: 'var(--text-muted)' }}>Status: </span>
                  <span style={{
                    color: remainingBudget >= 0 ? 'var(--retro-green)' : 'var(--retro-red)',
                    fontWeight: 700,
                  }}>
                    {remainingBudget >= 0 ? '✓ SURPLUS' : '✗ DEFISIT'}
                  </span>
                </div>
              </div>
              <div className="stat-card__icon" style={{ background: '#FFE0B2', padding: '4px' }}>
                <img src="/images/tag.png" alt="Budget Tag" style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }} />
              </div>
            </div>
          </div>
        </Col>

        {/* Real Balance */}
        <Col xs={24} sm={12} lg={6}>
          <div className="stat-card anim-fade-up anim-d4">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
              <div>
                <div className="stat-card__label">Sisa Saldo Utama</div>
                <div className="stat-card__value" style={{ color: 'var(--retro-blue)' }}>
                  {formatRupiah(data?.all_time_balance)}
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginTop: 8, fontSize: 12, fontFamily: 'var(--font)' }}>
                  <WalletOutlined style={{ color: 'var(--retro-blue)' }} />
                  <span style={{ color: 'var(--text-muted)' }}>Keadaan: </span>
                  <span style={{
                    color: (data?.all_time_balance ?? 0) >= 0 ? 'var(--retro-green)' : 'var(--retro-red)',
                    fontWeight: 700,
                  }}>
                    {(data?.all_time_balance ?? 0) >= 0 ? '✓ SURPLUS' : '✗ MINUS'}
                  </span>
                </div>
              </div>
              <div className="stat-card__icon" style={{ background: '#E3F2FD', padding: '4px' }}>
                <img src="/images/balance.png" alt="Balance" style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }} />
              </div>
            </div>
          </div>
        </Col>
      </Row>

      {/* ── CHARTS ── */}
      <Row gutter={[16, 16]} style={{ marginTop: 16 }}>
        {/* Trend Chart */}
        <Col xs={24} xl={16}>
          <div className="card" style={{ position: 'relative' }}>
            <div className="card-header" style={{ marginBottom: 16 }}>
              <div>
                <div className="card-title">
                  {trendPeriod === 'daily' ? 'Tren Cashflow Harian' : trendPeriod === 'weekly' ? 'Tren Cashflow Mingguan' : 'Tren Cashflow Bulanan'}
                </div>
                <span style={{ color: 'var(--text-muted)', fontSize: 11, fontFamily: 'var(--font)' }}>
                  Arus pemasukan dan pengeluaran {trendPeriod === 'daily' ? 'harian' : trendPeriod === 'weekly' ? 'mingguan' : 'bulanan'}
                </span>
              </div>
              <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                <button 
                  className={`btn btn-sm ${trendPeriod === 'daily' ? 'btn-primary' : 'btn-secondary'}`} 
                  onClick={() => handlePeriodChange('daily')}
                  style={{ fontSize: 11, padding: '2px 8px', height: 'auto' }}
                >
                  Harian
                </button>
                <button 
                  className={`btn btn-sm ${trendPeriod === 'weekly' ? 'btn-primary' : 'btn-secondary'}`} 
                  onClick={() => handlePeriodChange('weekly')}
                  style={{ fontSize: 11, padding: '2px 8px', height: 'auto' }}
                >
                  Mingguan
                </button>
                <button 
                  className={`btn btn-sm ${trendPeriod === 'monthly' ? 'btn-primary' : 'btn-secondary'}`} 
                  onClick={() => handlePeriodChange('monthly')}
                  style={{ fontSize: 11, padding: '2px 8px', height: 'auto' }}
                >
                  Bulanan
                </button>
              </div>
            </div>

            <div style={{ width: '100%', height: 260, position: 'relative' }}>
              {chartLoading && (
                <div style={{
                  position: 'absolute', inset: 0, background: 'rgba(255,255,255,0.6)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 10
                }}>
                  <Spin size="default" />
                </div>
              )}
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={data?.spending_trend || []} margin={{ top: 10, right: 10, left: -10, bottom: 0 }}>
                  <CartesianGrid strokeDasharray="3 3" stroke="rgba(0,0,0,0.08)" />
                  <XAxis dataKey="date" axisLine={{ stroke: '#1a1a2e', strokeWidth: 2 }} tickLine={{ stroke: '#1a1a2e' }} tick={{ fontSize: 11, fill: 'var(--text-secondary)', fontFamily: 'var(--font)' }} />
                  <YAxis axisLine={{ stroke: '#1a1a2e', strokeWidth: 2 }} tickLine={{ stroke: '#1a1a2e' }} tick={{ fontSize: 11, fill: 'var(--text-secondary)', fontFamily: 'var(--font)' }} tickFormatter={formatShort} />
                  <Tooltip contentStyle={retroTooltipStyle} formatter={(val) => formatRupiah(val)} />
                  <Legend iconType="square" wrapperStyle={{ fontFamily: 'var(--font)', fontSize: 11 }} />
                  <Bar dataKey="income" name="Pemasukan" fill="var(--retro-blue)" stroke="var(--retro-black)" strokeWidth={2} />
                  <Bar dataKey="expense" name="Pengeluaran" fill="var(--retro-orange)" stroke="var(--retro-black)" strokeWidth={2} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>
        </Col>

        {/* Category Pie */}
        <Col xs={24} xl={8}>
          <div className="card" style={{ height: '100%' }}>
            <div className="card-title" style={{ marginBottom: 14 }}>Distribusi Pengeluaran</div>

            {data?.current_month_category_breakdown?.length > 0 ? (
              <>
                <div style={{ width: '100%', height: 160 }}>
                  <ResponsiveContainer width="100%" height="100%">
                    <PieChart>
                      <Pie
                        data={data.current_month_category_breakdown}
                        cx="50%" cy="50%"
                        innerRadius={45} outerRadius={68}
                        paddingAngle={2}
                        dataKey="total"
                        nameKey="category"
                        strokeWidth={2}
                        stroke="#1a1a2e"
                      >
                        {data.current_month_category_breakdown.map((entry, index) => (
                          <Cell key={`cell-${index}`} fill={RETRO_COLORS[index % RETRO_COLORS.length]} />
                        ))}
                      </Pie>
                      <Tooltip contentStyle={retroTooltipStyle} formatter={(val) => formatRupiah(val)} />
                    </PieChart>
                  </ResponsiveContainer>
                </div>

                <div style={{ marginTop: 12 }}>
                  {data.current_month_category_breakdown.slice(0, 4).map((cat, i) => (
                    <div
                      key={i}
                      style={{
                        display: 'flex', alignItems: 'center', justifyContent: 'space-between',
                        padding: '5px 0',
                        borderBottom: i < Math.min(data.current_month_category_breakdown.length, 4) - 1 ? '1px dashed var(--retro-gray)' : 'none',
                      }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                        <div style={{
                          width: 20, height: 20,
                          border: '2px solid var(--retro-black)',
                          background: RETRO_COLORS[i % RETRO_COLORS.length],
                          display: 'flex', alignItems: 'center', justifyContent: 'center',
                          padding: '2px',
                        }}>
                          <img
                            src={getCategoryIcon(cat.category)}
                            alt={cat.category}
                            style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }}
                          />
                        </div>
                        <Text style={{ fontSize: 12, color: 'var(--text-secondary)', fontFamily: 'var(--font)' }}>{stripEmojis(cat.category)}</Text>
                      </div>
                      <Text strong style={{ fontSize: 12, fontFamily: 'var(--font)' }}>{formatRupiah(cat.total)}</Text>
                    </div>
                  ))}
                </div>
              </>
            ) : (
              <div style={{ textAlign: 'center', padding: '40px 0', color: 'var(--text-muted)', fontFamily: 'var(--font-pixel)', fontSize: 18 }}>
                NO DATA YET
              </div>
            )}
          </div>
        </Col>
      </Row>

      {/* ── TIPS & RECENT TRANSACTIONS ── */}
      <Row gutter={[16, 16]} style={{ marginTop: 16 }}>
        <Col xs={24}>
          <div className="tips-bubble" style={{ marginTop: 8 }}>
            <span className="tips-bubble-icon">★</span>
            <div style={{ marginTop: 6 }}>
              <div className="tips-bubble-tag">Tips Keuangan Pengguna</div>
              <div className="tips-bubble-text">"{tip}"</div>
            </div>
          </div>
        </Col>

        <Col xs={24}>
          <div className="card">
            <div className="card-header" style={{ marginBottom: 12 }}>
              <div className="card-title">Transaksi Terakhir</div>
              <a href="/transactions" className="btn btn-secondary btn-sm" style={{ display: 'inline-flex', alignItems: 'center' }}>
                Lihat Semua <ArrowRightOutlined style={{ fontSize: 10, marginLeft: 4 }} />
              </a>
            </div>

            <Table
              dataSource={data?.recent_transactions || []}
              columns={recentColumns}
              rowKey="id"
              pagination={false}
              size="middle"
            />

            {(!data?.recent_transactions || data.recent_transactions.length === 0) && (
              <div style={{
                textAlign: 'center', padding: '32px 0',
                fontFamily: 'var(--font-pixel)', fontSize: 18,
                color: 'var(--text-muted)',
              }}>
                BELUM ADA TRANSAKSI
              </div>
            )}
          </div>
        </Col>
      </Row>
    </div>
  );
};

export default Dashboard;
