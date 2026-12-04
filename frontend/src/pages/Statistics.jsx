import { useEffect, useState } from 'react';
import { Row, Col, Table, Tag, Spin, Progress, Space } from 'antd';
import { TrendingUp, TrendingDown, BarChart3, PieChart as PieIcon, Activity, Award } from 'lucide-react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend,
  PieChart, Pie, Cell, LineChart, Line, AreaChart, Area,
} from 'recharts';
import dashboardService from '../services/dashboardService';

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

const formatRupiah = (value) =>
  new Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', minimumFractionDigits: 0 }).format(value ?? 0);

const Statistics = () => {
  const [data, setData]       = useState(null);
  const [loading, setLoading] = useState(true);
  const [trendPeriod, setTrendPeriod] = useState('daily');
  const [chartLoading, setChartLoading] = useState(false);

  useEffect(() => { fetchStatistics('daily'); }, []);

  const fetchStatistics = async (period = 'daily') => {
    try {
      const result = await dashboardService.getData({ trend: period });
      setData(result);
    } catch (err) {
      console.error('Failed to fetch statistics:', err);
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
      console.error('Failed to fetch statistics:', err);
    } finally {
      setChartLoading(false);
    }
  };

  if (loading) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', minHeight: '60vh', gap: 16 }}>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 24, color: 'var(--text-primary)' }}>CALCULATING...</div>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-blue)', animation: 'blink 1s step-end infinite' }}>▌</div>
      </div>
    );
  }

  const totalIncome  = data?.total_income || 0;
  const totalExpense = data?.total_expense || 0;
  const savingRate   = totalIncome > 0 ? Math.max(0, Math.round(((totalIncome - totalExpense) / totalIncome) * 100)) : 0;

  const categories  = data?.category_breakdown || [];
  const topCategory = categories.length > 0 ? categories[0] : null;

  const scoreLabel = savingRate >= 40 ? 'A+' : savingRate >= 25 ? 'A' : savingRate >= 15 ? 'B' : savingRate >= 5 ? 'C' : 'D';
  const isHealthy = totalIncome > totalExpense;
  const isBreakeven = totalIncome === totalExpense;

  const retroTooltipStyle = {
    background: 'var(--retro-cream)', border: '2px solid var(--retro-black)',
    borderRadius: 0, fontFamily: 'var(--font)', color: 'var(--text-primary)',
    fontSize: 12, boxShadow: 'var(--shadow-raised-sm)',
  };

  const categoryColumns = [
    {
      title: 'Kategori', dataIndex: 'category', key: 'category',
      render: (text, record) => (
        <Space>
          <div style={{
            width: 20, height: 20,
            border: '2px solid var(--retro-black)',
            background: record.color,
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            padding: '2px',
          }}>
            <img
              src={getCategoryIcon(text)}
              alt={text}
              style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }}
            />
          </div>
          <span style={{ fontWeight: 700, fontSize: 13 }}>{stripEmojis(text)}</span>
        </Space>
      ),
    },
    {
      title: 'Jumlah', dataIndex: 'total', key: 'total', align: 'right',
      render: (val) => <span style={{ fontWeight: 700, color: 'var(--retro-red)', fontSize: 13 }}>{formatRupiah(val)}</span>,
    },
    {
      title: 'Proporsi', key: 'proportion', align: 'right',
      render: (_, record) => {
        const percent = totalExpense > 0 ? Math.round((record.total / totalExpense) * 100) : 0;
        return <span className="badge badge-violet">{percent}%</span>;
      },
    },
  ];

  return (
    <div>
      <div className="page-header">
        <div>
          <div className="page-title">Statistik</div>
          <div className="page-subtitle">Pantau pola pengeluaran dan performa tabunganmu</div>
        </div>
      </div>

      {/* Key Metrics */}
      <Row gutter={[12, 12]} style={{ marginBottom: 16 }}>
        {/* Saving Rate */}
        <Col xs={24} md={12} lg={8} className="anim-fade-up anim-d1">
          <div className="card" style={{ height: '100%' }}>
            <div className="card-header"><span className="card-title">Rasio Menabung</span></div>
            <div style={{ textAlign: 'center', padding: '12px 0' }}>
              <div style={{
                fontFamily: 'var(--font-pixel)', fontSize: 48,
                color: savingRate >= 20 ? 'var(--retro-green)' : 'var(--retro-red)',
                marginBottom: 8,
              }}>
                {savingRate}%
              </div>
              <div className="progress-track" style={{ maxWidth: 200, margin: '0 auto', marginBottom: 12 }}>
                <div className={`progress-fill ${savingRate >= 20 ? 'success' : ''}`} style={{ width: `${Math.min(100, savingRate * 5)}%` }} />
              </div>
              <div style={{ fontSize: 12, color: 'var(--text-secondary)', fontFamily: 'var(--font)' }}>
                {savingRate >= 20 ? 'Di atas target 20%!' : 'Target: 20%'}
              </div>
            </div>
          </div>
        </Col>

        {/* Top Category */}
        <Col xs={24} md={12} lg={8} className="anim-fade-up anim-d2">
          <div className="card" style={{ height: '100%' }}>
            <div className="card-header"><span className="card-title">Paling Boros</span></div>
            {topCategory ? (
              <div>
                <div style={{ marginBottom: 12 }}>
                  <div style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase', marginBottom: 4 }}>Kategori:</div>
                  <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 24, color: topCategory.color }}>{stripEmojis(topCategory.category)}</div>
                  <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-red)', marginTop: 2 }}>{formatRupiah(topCategory.total)}</div>
                </div>
                <div style={{
                  padding: '8px 12px', background: 'var(--retro-gray-light)',
                  border: '2px solid var(--retro-black)', fontSize: 12,
                  color: 'var(--text-secondary)', fontFamily: 'var(--font)', lineHeight: 1.6,
                }}>
                  ★ Coba limit anggaran untuk <strong>{stripEmojis(topCategory.category)}</strong>!
                </div>
              </div>
            ) : (
              <div style={{ textAlign: 'center', padding: '24px 0', fontFamily: 'var(--font-pixel)', fontSize: 18, color: 'var(--text-muted)' }}>NO DATA</div>
            )}
          </div>
        </Col>

        {/* Health */}
        <Col xs={24} lg={8} className="anim-fade-up anim-d3">
          <div className="card" style={{ height: '100%' }}>
            <div className="card-header"><span className="card-title">Kesehatan</span></div>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <div>
                <div style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase', marginBottom: 6 }}>Status:</div>
                <span className={`badge ${isHealthy ? 'badge-success' : isBreakeven ? 'badge-warning' : 'badge-danger'}`}>
                  {isHealthy ? '✓ SURPLUS' : isBreakeven ? '= IMPAS' : '✗ DEFISIT'}
                </span>
              </div>
              <div>
                <div style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase', marginBottom: 6 }}>Skor:</div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                  <div className="progress-track" style={{ flex: 1 }}>
                    <div className="progress-fill" style={{ width: `${Math.min(100, savingRate * 5)}%` }} />
                  </div>
                  <div style={{
                    fontFamily: 'var(--font-pixel)', fontSize: 28,
                    color: savingRate >= 25 ? 'var(--retro-green)' : savingRate >= 15 ? 'var(--retro-orange)' : 'var(--retro-red)',
                    minWidth: 36, textAlign: 'right',
                  }}>
                    {scoreLabel}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </Col>
      </Row>

      {/* Charts */}
      <Row gutter={[12, 12]} style={{ marginBottom: 12 }}>
        <Col xs={24} lg={14} className="anim-fade-up anim-d3">
          <div className="card" style={{ position: 'relative' }}>
            <div className="card-header" style={{ marginBottom: 16 }}>
              <div>
                <span className="card-title">
                  {trendPeriod === 'daily' ? 'Tren Cashflow Harian' : trendPeriod === 'weekly' ? 'Tren Cashflow Mingguan' : 'Tren Cashflow Bulanan'}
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

            <div style={{ width: '100%', height: 280, position: 'relative' }}>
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
                  <XAxis dataKey="date" tickLine={{ stroke: '#1a1a2e' }} axisLine={{ stroke: '#1a1a2e', strokeWidth: 2 }} style={{ fontSize: 11, fontFamily: 'var(--font)' }} />
                  <YAxis tickLine={{ stroke: '#1a1a2e' }} axisLine={{ stroke: '#1a1a2e', strokeWidth: 2 }} style={{ fontSize: 11, fontFamily: 'var(--font)' }} />
                  <Tooltip formatter={(val) => formatRupiah(val)} contentStyle={retroTooltipStyle} />
                  <Legend iconType="square" wrapperStyle={{ fontFamily: 'var(--font)', fontSize: 11 }} />
                  <Bar dataKey="income" name="Pemasukan" fill="var(--retro-green)" stroke="var(--retro-black)" strokeWidth={2} />
                  <Bar dataKey="expense" name="Pengeluaran" fill="var(--retro-red)" stroke="var(--retro-black)" strokeWidth={2} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>
        </Col>

        <Col xs={24} lg={10} className="anim-fade-up anim-d4">
          <div className="card" style={{ height: '100%' }}>
            <div className="card-header"><span className="card-title">Proporsi</span></div>
            {categories.length > 0 ? (
              <ResponsiveContainer width="100%" height={280}>
                <PieChart>
                  <Pie data={categories} cx="50%" cy="42%" innerRadius={50} outerRadius={85} paddingAngle={2} dataKey="total" nameKey="category" stroke="#1a1a2e" strokeWidth={2}>
                    {categories.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={RETRO_COLORS[index % RETRO_COLORS.length]} />
                    ))}
                  </Pie>
                  <Tooltip formatter={(val) => formatRupiah(val)} contentStyle={retroTooltipStyle} />
                  <Legend layout="horizontal" align="center" verticalAlign="bottom" iconType="square" iconSize={10} wrapperStyle={{ fontFamily: 'var(--font)', fontSize: 11 }} />
                </PieChart>
              </ResponsiveContainer>
            ) : (
              <div style={{ textAlign: 'center', padding: '60px 0', fontFamily: 'var(--font-pixel)', fontSize: 18, color: 'var(--text-muted)' }}>NO DATA</div>
            )}
          </div>
        </Col>
      </Row>

      {/* Category Table */}
      <div className="card anim-fade-up">
        <div className="card-header"><span className="card-title">Rincian per Kategori</span></div>
        <Table dataSource={categories} columns={categoryColumns} rowKey="category" pagination={false} size="middle" locale={{ emptyText: 'Belum ada data' }} />
      </div>
    </div>
  );
};

export default Statistics;
