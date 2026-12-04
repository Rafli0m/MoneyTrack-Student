import { useEffect, useState } from 'react';
import { Modal, Form, Input, InputNumber, DatePicker, Select } from 'antd';
import dayjs from 'dayjs';
import categoryService from '../../services/categoryService';
import dashboardService from '../../services/dashboardService';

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

const formatRupiah = (value) => {
  return new Intl.NumberFormat('id-ID', {
    style: 'currency', currency: 'IDR', minimumFractionDigits: 0,
  }).format(value ?? 0);
};

const TransactionForm = ({ open, onCancel, onOk, initialValues, isEdit }) => {
  const [form] = Form.useForm();
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(false);
  const [activeType, setActiveType] = useState('expense');
  const [budgetData, setBudgetData] = useState({ budget: 0, expense: 0, income: 0 });

  // Watches for Real-Time Live Preview
  const formKeterangan = Form.useWatch('keterangan', form);
  const formNominal = Form.useWatch('nominal', form) || 0;
  const formTanggal = Form.useWatch('tanggal', form);
  const formCategoryId = Form.useWatch('category_id', form);

  const selectedCat = categories.find((c) => c.id === formCategoryId);
  const selectedCatName = selectedCat ? selectedCat.nama_kategori : '';

  useEffect(() => {
    if (open) {
      fetchCategories();
      fetchBudgetData();
      if (isEdit && initialValues) {
        form.setFieldsValue({
          ...initialValues,
          tanggal: dayjs(initialValues.tanggal),
        });
        setActiveType(initialValues.tipe || 'expense');
      } else {
        form.resetFields();
        form.setFieldsValue({ tanggal: dayjs(), tipe: 'expense' });
        setActiveType('expense');
      }
    }
  }, [open, isEdit, initialValues]);

  const fetchCategories = async () => {
    try {
      const data = await categoryService.getAll();
      setCategories(data);
      
      // Auto-assign "Lainnya" category if on income tab and no category_id is set yet
      if (activeType === 'income' && !form.getFieldValue('category_id')) {
        const defaultCat = data.find(
          (c) =>
            c.nama_kategori.toLowerCase().includes('lain') ||
            c.nama_kategori.toLowerCase().includes('other')
        ) || data[0];
        if (defaultCat) {
          form.setFieldsValue({ category_id: defaultCat.id });
        }
      }
    } catch (err) {
      console.error(err);
    }
  };

  const fetchBudgetData = async () => {
    try {
      const result = await dashboardService.getData();
      setBudgetData({
        budget: result.monthly_budget || 0,
        expense: result.total_expense || 0,
        income: result.total_income || 0,
      });
    } catch (err) {
      console.error('Failed to fetch budget status:', err);
    }
  };

  const handleTypeChange = (type) => {
    setActiveType(type);
    form.setFieldsValue({ tipe: type });
    if (type === 'income') {
      const defaultCat = categories.find(
        (c) =>
          c.nama_kategori.toLowerCase().includes('lain') ||
          c.nama_kategori.toLowerCase().includes('other')
      ) || categories[0];
      if (defaultCat) {
        form.setFieldsValue({ category_id: defaultCat.id });
      }
    } else {
      // Clear category when switching to expense so user chooses
      form.setFieldsValue({ category_id: undefined });
    }
  };

  const handleOk = async () => {
    try {
      const values = await form.validateFields();
      setLoading(true);
      await onOk({
        ...values,
        tanggal: values.tanggal.format('YYYY-MM-DD'),
      });
      form.resetFields();
    } catch (err) {
      if (err.errorFields) return; // form validation error
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  // Live Calculations for Impact Box
  const currentRemainingBudget = Math.max(0, budgetData.budget - budgetData.expense);
  const remainingAfterTransaction = budgetData.budget - budgetData.expense - formNominal;
  const currentBalance = budgetData.income - budgetData.expense;

  return (
    <Modal
      title={isEdit ? 'Edit Transaksi' : 'Tambah Transaksi'}
      open={open}
      onCancel={onCancel}
      onOk={handleOk}
      confirmLoading={loading}
      destroyOnClose
      width={500}
      okText="SIMPAN"
      cancelText="BATAL"
    >
      <div style={{ marginTop: 16 }}>
        {/* ── RETRO TAB SELECTOR ── */}
        <div style={{ display: 'flex', border: '3px solid var(--retro-black)', marginBottom: 16 }}>
          <button
            type="button"
            onClick={() => handleTypeChange('expense')}
            style={{
              flex: 1,
              padding: '10px 0',
              fontFamily: 'var(--font-pixel)',
              fontSize: 14,
              cursor: 'pointer',
              border: 'none',
              background: activeType === 'expense' ? 'var(--retro-red)' : 'var(--retro-gray-light)',
              color: activeType === 'expense' ? 'white' : 'var(--text-primary)',
              borderRight: '3px solid var(--retro-black)',
              transition: 'all 0.1s',
              fontWeight: 'bold',
            }}
          >
            💸 PENGELUARAN
          </button>
          <button
            type="button"
            onClick={() => handleTypeChange('income')}
            style={{
              flex: 1,
              padding: '10px 0',
              fontFamily: 'var(--font-pixel)',
              fontSize: 14,
              cursor: 'pointer',
              border: 'none',
              background: activeType === 'income' ? 'var(--retro-green)' : 'var(--retro-gray-light)',
              color: activeType === 'income' ? 'white' : 'var(--text-primary)',
              transition: 'all 0.1s',
              fontWeight: 'bold',
            }}
          >
            💰 PEMASUKAN
          </button>
        </div>

        {/* ── LIVE PREVIEW CARD ── */}
        <div style={{
          border: '3px solid var(--retro-black)',
          padding: '12px',
          background: 'var(--retro-white)',
          marginBottom: 16,
          boxShadow: 'var(--shadow-raised-sm)',
        }}>
          <div style={{
            fontFamily: 'var(--font-pixel)',
            fontSize: 11,
            color: 'var(--text-muted)',
            textTransform: 'uppercase',
            marginBottom: 8,
            borderBottom: '2px dashed var(--retro-gray)',
            paddingBottom: 4,
          }}>
            Live Preview Transaksi:
          </div>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
              <div style={{
                width: 36, height: 36,
                border: '2px solid var(--retro-black)',
                background: activeType === 'income' ? '#E8F5E9' : '#FFF3E0',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                padding: '4px',
              }}>
                <img 
                  src={activeType === 'income' ? '/images/income.png' : '/images/expense.png'} 
                  alt={activeType} 
                  style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }} 
                />
              </div>
              <div>
                <span style={{ fontSize: 13, fontWeight: 700, display: 'block', color: 'var(--text-primary)' }}>
                  {stripEmojis(formKeterangan) || (activeType === 'income' ? 'Pemasukan Baru' : 'Pengeluaran Baru')}
                </span>
                <span style={{ color: 'var(--text-muted)', fontSize: 11, display: 'block' }}>
                  {selectedCatName ? stripEmojis(selectedCatName) : '-'}
                </span>
              </div>
            </div>
            <div style={{ textAlign: 'right' }}>
              <span style={{
                color: activeType === 'income' ? 'var(--retro-green)' : 'var(--retro-red)',
                fontWeight: 700,
                fontFamily: 'var(--font)',
                fontSize: 14,
              }}>
                {activeType === 'income' ? '+' : '-'} {formatRupiah(formNominal)}
              </span>
              <div style={{ fontSize: 10, color: 'var(--text-secondary)', marginTop: 2, fontFamily: 'var(--font)' }}>
                {formTanggal ? dayjs(formTanggal).format('DD MMM YYYY') : dayjs().format('DD MMM YYYY')}
              </div>
            </div>
          </div>
        </div>

        {/* ── FINANCIAL IMPACT BOX ── */}
        {activeType === 'expense' && budgetData.budget > 0 && (
          <div style={{
            background: remainingAfterTransaction < 0 ? '#FFE0E0' : 'var(--retro-blue-light)',
            border: '3px solid var(--retro-black)',
            padding: '10px 12px',
            marginBottom: 16,
            fontSize: 12,
            color: 'var(--text-primary)',
            fontFamily: 'var(--font)',
          }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
              <span>Sisa Anggaran Saat Ini:</span>
              <strong>{formatRupiah(currentRemainingBudget)}</strong>
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
              <span>Setelah Transaksi Ini:</span>
              <strong style={{ color: remainingAfterTransaction < 0 ? 'var(--retro-red)' : 'inherit' }}>
                {formatRupiah(remainingAfterTransaction)}
              </strong>
            </div>
            {remainingAfterTransaction < 0 && (
              <div style={{
                marginTop: 6,
                fontFamily: 'var(--font-pixel)',
                color: 'var(--retro-red)',
                animation: 'blink 1s step-end infinite',
                fontSize: 10,
                fontWeight: 'bold',
              }}>
                ⚠ WARNING: MELEBIHI LIMIT ANGGARAN BULANAN!
              </div>
            )}
          </div>
        )}

        {activeType === 'income' && (
          <div style={{
            background: '#E8F5E9',
            border: '3px solid var(--retro-black)',
            padding: '10px 12px',
            marginBottom: 16,
            fontSize: 12,
            color: 'var(--text-primary)',
            fontFamily: 'var(--font)',
          }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
              <span>Total Saldo Saat Ini:</span>
              <strong>{formatRupiah(currentBalance)}</strong>
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
              <span>Setelah Pemasukan Ini:</span>
              <strong style={{ color: 'var(--retro-green)' }}>
                {formatRupiah(currentBalance + formNominal)}
              </strong>
            </div>
          </div>
        )}

        <Form form={form} layout="vertical">
          <Form.Item name="tipe" hidden>
            <Input />
          </Form.Item>

          <Form.Item
            name="tanggal"
            label="Tanggal"
            rules={[{ required: true, message: 'Tanggal wajib diisi' }]}
          >
            <DatePicker style={{ width: '100%' }} />
          </Form.Item>

          {activeType === 'expense' ? (
            <Form.Item
              name="category_id"
              label="Kategori"
              rules={[{ required: true, message: 'Kategori wajib dipilih' }]}
            >
              <Select
                placeholder="Pilih kategori"
                options={categories.map((c) => ({ value: c.id, label: stripEmojis(c.nama_kategori) }))}
              />
            </Form.Item>
          ) : (
            <Form.Item name="category_id" hidden>
              <Input />
            </Form.Item>
          )}

          <Form.Item
            name="nominal"
            label="Nominal"
            rules={[{ required: true, message: 'Nominal wajib diisi' }]}
          >
            <InputNumber
              style={{ width: '100%' }}
              min={0}
              formatter={(value) => `Rp ${value}`.replace(/\B(?=(\d{3})+(?!\d))/g, '.')}
              parser={(value) => value.replace(/Rp\s?|(\.)/g, '')}
              placeholder="Masukkan nominal"
            />
          </Form.Item>

          <Form.Item name="keterangan" label="Keterangan">
            <Input.TextArea rows={3} placeholder="Keterangan (opsional)" />
          </Form.Item>
        </Form>
      </div>
    </Modal>
  );
};

export default TransactionForm;

