import { useEffect, useState, useCallback } from 'react';
import { Table, Tag, Input, DatePicker, Select, Modal, message, Row, Col } from 'antd';
import { Eye, Search, RotateCcw, Filter, FileText, Heart, Download } from 'lucide-react';
import transactionService from '../services/transactionService';
import categoryService from '../services/categoryService';
import settingsService from '../services/settingsService';
import dayjs from 'dayjs';
import { useAuth } from '../context/AuthContext';
import { formatRupiah } from '../utils/format';

const { RangePicker } = DatePicker;

const Reports = () => {
  const { user } = useAuth();
  const [categories, setCategories] = useState([]);
  const [transactions, setTransactions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [total, setTotal] = useState(0);
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(10);

  const [filters, setFilters] = useState({
    date_from: '', date_to: '', category_id: '', tipe: '', search: '',
  });

  const [parentModalVisible, setParentModalVisible] = useState(false);
  const [reportSummary, setReportSummary] = useState({
    totalIncome: 0, totalExpense: 0, monthlyBudget: 0, remainingBudget: 0, periodText: '', topCategories: [],
  });



  const fetchCategories = useCallback(async () => {
    try { const data = await categoryService.getAll(); setCategories(data); } catch (err) { console.error(err); }
  }, []);

  const fetchTransactions = useCallback(async (page, limit, activeFilters) => {
    setLoading(true);
    try {
      const params = { page, per_page: limit, ...activeFilters };
      const response = await transactionService.getAll(params);
      setTransactions(response.data); setTotal(response.total);
    } catch (err) { console.error(err); message.error('Gagal memuat data'); }
    finally { setLoading(false); }
  }, []);

  useEffect(() => {
    const init = async () => {
      await fetchCategories();
      await fetchTransactions(1, 10, { date_from: '', date_to: '', category_id: '', tipe: '', search: '' });
    };
    init();
  }, [fetchCategories, fetchTransactions]);

  const handleTableChange = (pagination) => {
    setCurrentPage(pagination.current); setPageSize(pagination.pageSize);
    fetchTransactions(pagination.current, pagination.pageSize, filters);
  };

  const handleApplyFilters = () => { setCurrentPage(1); fetchTransactions(1, pageSize, filters); };
  const handleResetFilters = () => {
    const cleared = { date_from: '', date_to: '', category_id: '', tipe: '', search: '' };
    setFilters(cleared); setCurrentPage(1); fetchTransactions(1, pageSize, cleared);
  };



  const handleGenerateParentReport = async () => {
    try {
      message.loading({ content: 'Menyiapkan...', key: 'generating' });

      // Fetch user's settings to get current monthly budget
      const settings = await settingsService.get();
      const budget = parseFloat(settings?.monthly_budget || 0);

      // Scope Parent Report to selected date range, or default to current month so it matches monthly_budget
      const reportDateFrom = filters.date_from || dayjs().startOf('month').format('YYYY-MM-DD');
      const reportDateTo = filters.date_to || dayjs().endOf('month').format('YYYY-MM-DD');

      const response = await transactionService.getAll({
        ...filters,
        tipe: '',
        date_from: reportDateFrom,
        date_to: reportDateTo,
        per_page: 1000,
      });
      const list = response.data || [];
      let income = 0, expense = 0; const catTotals = {};
      list.forEach(t => {
        if (t.tipe === 'income') { income += parseFloat(t.nominal); }
        else { expense += parseFloat(t.nominal); const cn = t.category?.nama_kategori || 'Lainnya'; catTotals[cn] = (catTotals[cn] || 0) + parseFloat(t.nominal); }
      });
      const topCats = Object.keys(catTotals).map(key => ({ category: key, total: catTotals[key] })).sort((a, b) => b.total - a.total).slice(0, 3);

      const remainingBudget = budget - expense;

      let periodText = '';
      if (filters.date_from && filters.date_to) {
        const start = dayjs(filters.date_from).format('DD MMM YYYY');
        const end = dayjs(filters.date_to).format('DD MMM YYYY');
        periodText = `${start} - ${end}`;
      } else {
        periodText = dayjs().format('MMMM YYYY');
      }

      setReportSummary({
        totalIncome: income,
        totalExpense: expense,
        monthlyBudget: budget,
        remainingBudget: remainingBudget,
        periodText: periodText,
        topCategories: topCats
      });
      message.destroy('generating'); setParentModalVisible(true);
    } catch { message.error({ content: 'Gagal menyusun laporan', key: 'generating' }); }
  };

  const handleExportCsv = async () => {
    try {
      message.loading({ content: 'Mengekspor CSV...', key: 'exporting_csv' });
      const response = await transactionService.getAll({ ...filters, page: 1, per_page: 1000 });
      const list = response.data || [];
      if (list.length === 0) {
        message.info({ content: 'Tidak ada data transaksi untuk diekspor.', key: 'exporting_csv' });
        return;
      }

      const escapeCsv = (val) => {
        const raw = `${val ?? ''}`;
        // Mitigate CSV Formula Injection (CWE-1236) in Excel / Calc / Sheets
        const safe = /^[\s\t\r\n]*[=+\-@\t\r]/.test(raw) ? `'${raw}` : raw;
        return `"${safe.replace(/"/g, '""')}"`;
      };
      const header = ['Tanggal', 'Tipe', 'Kategori', 'Keterangan', 'Nominal'];
      const rows = list.map((t) => [
        dayjs(t.tanggal).format('YYYY-MM-DD'),
        t.tipe === 'income' ? 'Pemasukan' : 'Pengeluaran',
        t.category?.nama_kategori || 'Lainnya',
        t.keterangan || '',
        parseFloat(t.nominal || 0),
      ]);

      const csvContent = '\uFEFF' + [header, ...rows].map((row) => row.map(escapeCsv).join(',')).join('\r\n');
      const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `moneytrack-laporan-${dayjs().format('YYYY-MM-DD')}.csv`;
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      URL.revokeObjectURL(url);
      message.success({ content: `Berhasil mengekspor ${list.length} transaksi ke CSV!`, key: 'exporting_csv' });
    } catch {
      message.error({ content: 'Gagal mengekspor CSV', key: 'exporting_csv' });
    }
  };

  const columns = [
    {
      title: 'Tanggal', dataIndex: 'tanggal', key: 'tanggal',
      render: (date) => <span style={{ fontSize: 12, color: 'var(--text-muted)', fontFamily: 'var(--font)' }}>{dayjs(date).format('DD MMM YYYY')}</span>,
    },
    {
      title: 'Tipe', dataIndex: 'tipe', key: 'tipe',
      render: (tipe) => <span className={`badge ${tipe === 'income' ? 'badge-success' : 'badge-danger'}`}>{tipe === 'income' ? '↑ IN' : '↓ OUT'}</span>,
    },
    {
      title: 'Kategori', dataIndex: 'category', key: 'category',
      render: (cat) => cat ? <Tag style={{ background: `${cat.color}22`, color: cat.color, fontWeight: 700 }}>{cat.nama_kategori}</Tag> : '-',
    },
    { title: 'Keterangan', dataIndex: 'keterangan', key: 'keterangan', ellipsis: true, render: (v) => <span style={{ fontSize: 13 }}>{v}</span> },
    {
      title: 'Nominal', dataIndex: 'nominal', key: 'nominal', align: 'right',
      render: (val, record) => <span style={{ color: record.tipe === 'income' ? 'var(--retro-green)' : 'var(--retro-red)', fontWeight: 700, fontFamily: 'var(--font)', fontSize: 13 }}>{record.tipe === 'income' ? '+' : '-'} {formatRupiah(val)}</span>,
    },
  ];

  return (
    <div>
      <div className="page-header">
        <div>
          <div className="page-title">Laporan</div>
          <div className="page-subtitle">Filter atau buat laporan untuk orang tua</div>
        </div>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <button className="btn btn-primary" onClick={handleExportCsv}>
            <Download size={14} /> EKSPOR CSV
          </button>
          <button className="btn btn-secondary" onClick={handleGenerateParentReport}>
            <Eye size={14} /> LAPORAN ORANG TUA
          </button>
        </div>
      </div>

      {/* Filters */}
      <div className="card anim-fade-up anim-d1" style={{ marginBottom: 16, padding: '14px 18px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 12 }}>
          <Filter size={14} color="var(--retro-blue)" />
          <span style={{ fontFamily: 'var(--font-pixel)', fontSize: 18, color: 'var(--text-primary)' }}>FILTER</span>
        </div>
        <Row gutter={[10, 10]}>
          <Col xs={24} sm={12} md={6}>
            <Input prefix={<Search size={12} color="var(--text-muted)" style={{ marginRight: 4 }} />} placeholder="Cari..." value={filters.search} onChange={(e) => setFilters({ ...filters, search: e.target.value })} style={{ height: 36 }} />
          </Col>
          <Col xs={24} sm={12} md={6}>
            <RangePicker style={{ width: '100%', height: 36 }} placeholder={['Mulai', 'Selesai']} value={filters.date_from ? [dayjs(filters.date_from), dayjs(filters.date_to)] : null} onChange={(dates) => setFilters({ ...filters, date_from: dates ? dates[0].format('YYYY-MM-DD') : '', date_to: dates ? dates[1].format('YYYY-MM-DD') : '' })} />
          </Col>
          <Col xs={12} sm={8} md={5}>
            <Select placeholder="Kategori" style={{ width: '100%', height: 36 }} value={filters.category_id || undefined} onChange={(val) => setFilters({ ...filters, category_id: val || '' })} allowClear options={categories.map(c => ({ value: c.id, label: c.nama_kategori }))} />
          </Col>
          <Col xs={12} sm={8} md={4}>
            <Select placeholder="Tipe" style={{ width: '100%', height: 36 }} value={filters.tipe || undefined} onChange={(val) => setFilters({ ...filters, tipe: val || '' })} allowClear options={[{ value: 'income', label: '↑ In' }, { value: 'expense', label: '↓ Out' }]} />
          </Col>
          <Col xs={24} sm={8} md={3}>
            <div style={{ display: 'flex', gap: 6 }}>
              <button className="icon-btn" onClick={handleResetFilters} title="Reset"><RotateCcw size={14} /></button>
              <button className="btn btn-primary btn-sm" onClick={handleApplyFilters} style={{ flex: 1, justifyContent: 'center' }}>GO</button>
            </div>
          </Col>
        </Row>
      </div>

      {/* Table */}
      <div className="card anim-fade-up anim-d2">
        <Table columns={columns} dataSource={transactions} rowKey="id" loading={loading}
          scroll={{ x: 'max-content' }}
          pagination={{ current: currentPage, pageSize, total, showSizeChanger: true, pageSizeOptions: ['10', '20', '50'], showTotal: (t) => `Total ${t}`, style: { padding: '12px 16px', fontFamily: 'var(--font)' } }}
          onChange={handleTableChange} size="middle" />
      </div>

      {/* Parent Report Modal */}
      <Modal title="LAPORAN KEUANGAN" open={parentModalVisible} onCancel={() => setParentModalVisible(false)}
        footer={[
          <button key="close" className="btn btn-secondary" onClick={() => setParentModalVisible(false)}>TUTUP</button>,
          <button key="print" className="btn btn-primary" onClick={() => window.print()} style={{ marginLeft: 8 }}><FileText size={14} /> CETAK</button>,
        ]} width={520}>
        <div className="printable-report">
          <div style={{ textAlign: 'center', padding: '16px 16px 0', marginBottom: 20 }}>
          <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 28, color: 'var(--text-primary)', textTransform: 'uppercase' }}>LAPORAN {user?.name || 'PENGGUNA'}</div>
          <div style={{ fontSize: 12, color: 'var(--text-muted)', fontFamily: 'var(--font)' }}>MoneyTrack</div>
          <div style={{ 
            fontSize: 11, 
            color: 'var(--text-secondary)', 
            fontFamily: 'var(--font-pixel)', 
            marginTop: 6,
            background: 'var(--retro-gray-light)',
            border: '2px solid var(--retro-black)',
            padding: '4px 8px',
            display: 'inline-block'
          }}>
            PERIODE: {reportSummary.periodText}
          </div>
        </div>
        <div style={{ padding: '0 16px 16px' }}>
          <div className="retro-divider" />
          <Row gutter={[10, 10]} style={{ marginBottom: 16 }}>
            <Col span={12}>
              <div style={{ padding: '12px', background: '#E3F2FD', border: '2px solid var(--retro-black)' }}>
                <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Anggaran</div>
                <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-blue)' }}>{formatRupiah(reportSummary.monthlyBudget)}</div>
              </div>
            </Col>
            <Col span={12}>
              <div style={{ padding: '12px', background: '#FFF3E0', border: '2px solid var(--retro-black)' }}>
                <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Pengeluaran</div>
                <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-red)' }}>{formatRupiah(reportSummary.totalExpense)}</div>
              </div>
            </Col>
            <Col span={24}>
              <div style={{ padding: '12px', background: '#E8F5E9', border: '2px solid var(--retro-black)', display: 'flex', alignItems: 'center', gap: 10 }}>
                <Heart size={18} color="var(--retro-green)" />
                <div>
                  <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Sisa Anggaran</div>
                  <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 22, color: reportSummary.remainingBudget >= 0 ? 'var(--retro-green)' : 'var(--retro-red)' }}>{formatRupiah(reportSummary.remainingBudget)}</div>
                </div>
              </div>
            </Col>
          </Row>
          <div className="retro-divider" />
          {/* AI Note */}
          <div style={{
            background: 'var(--retro-gray-light)', border: '2px solid var(--retro-black)',
            padding: '12px', marginBottom: 16, display: 'flex', gap: 10,
          }}>
            <FileText size={24} color="var(--retro-blue)" style={{ flexShrink: 0 }} />
            <div>
              <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 14, color: 'var(--retro-blue)', textTransform: 'uppercase', marginBottom: 4 }}>CATATAN :</div>
              <div style={{ fontSize: 12, color: 'var(--text-secondary)', lineHeight: 1.6, fontFamily: 'var(--font)' }}>
                {reportSummary.remainingBudget >= 0 ? (
                  <span>
                    "{user?.name || 'Pengguna'} berhasil menghemat anggaran sebesar <strong>{formatRupiah(reportSummary.remainingBudget)}</strong> untuk ditabung. Nilai kemandirian: <strong style={{ color: 'var(--retro-orange)' }}>★★★★★</strong>"
                  </span>
                ) : (
                  <span>
                    "{user?.name || 'Pengguna'} melebihi anggaran sebesar <strong>{formatRupiah(Math.abs(reportSummary.remainingBudget))}</strong>. Perlu lebih berhemat lagi! Nilai kemandirian: <strong style={{ color: 'var(--retro-orange)' }}>★★★☆☆</strong>"
                  </span>
                )}
              </div>
            </div>
          </div>
          {/* Top Categories */}
          {reportSummary.topCategories.length > 0 && (
            <div>
              <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 16, color: 'var(--text-primary)', textTransform: 'uppercase', marginBottom: 10 }}>TOP 3 BELANJA:</div>
              {reportSummary.topCategories.map((cat, idx) => (
                <div key={cat.category} style={{
                  display: 'flex', justifyContent: 'space-between', alignItems: 'center',
                  background: 'var(--retro-white)', padding: '8px 12px', marginBottom: 6,
                  border: '2px solid var(--retro-black)',
                }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <span className="badge badge-violet" style={{ minWidth: 22, justifyContent: 'center' }}>{idx + 1}</span>
                    <span style={{ fontSize: 13, fontWeight: 700 }}>{cat.category}</span>
                  </div>
                  <span style={{ fontFamily: 'var(--font)', fontSize: 13, fontWeight: 700, color: 'var(--retro-red)' }}>{formatRupiah(cat.total)}</span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </Modal>


    </div>
  );
};

export default Reports;
