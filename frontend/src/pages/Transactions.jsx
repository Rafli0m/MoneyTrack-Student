import { useEffect, useState, useCallback } from 'react';
import {
  Table, Space, Tag, Typography, Input, Select, DatePicker,
  Popconfirm, message, Row, Col
} from 'antd';
import {
  PlusOutlined, EditOutlined, DeleteOutlined, SearchOutlined,
  FilterOutlined, CalendarOutlined,
} from '@ant-design/icons';
import transactionService from '../services/transactionService';
import categoryService from '../services/categoryService';
import TransactionForm from '../components/transaction/TransactionForm';
import dayjs from 'dayjs';
import { formatRupiah } from '../utils/format';

const { Text } = Typography;
const { RangePicker } = DatePicker;

const Transactions = () => {
  const [transactions, setTransactions] = useState([]);
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(false);
  const [pagination, setPagination] = useState({ current: 1, pageSize: 10, total: 0 });
  const [filters, setFilters] = useState({});
  const [modalOpen, setModalOpen] = useState(false);
  const [editRecord, setEditRecord] = useState(null);
  const [searchText, setSearchText] = useState('');

  const fetchTransactions = useCallback(async (page = 1, pageSize = 10, extraFilters = {}) => {
    setLoading(true);
    try {
      const params = { page, per_page: pageSize, ...filters, ...extraFilters };
      const data = await transactionService.getAll(params);
      setTransactions(data.data || []);
      setPagination({ current: data.current_page, pageSize: data.per_page, total: data.total });
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  }, [filters]);

  const fetchCategories = useCallback(async () => {
    try {
      const data = await categoryService.getAll();
      setCategories(data);
    } catch (err) {
      console.error(err);
    }
  }, []);

  useEffect(() => {
    const loadCategories = async () => { await fetchCategories(); };
    loadCategories();
  }, [fetchCategories]);

  useEffect(() => {
    const loadTx = async () => { await fetchTransactions(); };
    loadTx();
  }, [fetchTransactions]);

  const handleTableChange = (pag) => {
    fetchTransactions(pag.current, pag.pageSize);
  };

  const handleAdd = () => {
    setEditRecord(null);
    setModalOpen(true);
  };

  const handleEdit = (record) => {
    setEditRecord(record);
    setModalOpen(true);
  };

  const handleDelete = async (id) => {
    try {
      await transactionService.delete(id);
      message.success('Transaksi berhasil dihapus');
      fetchTransactions(pagination.current, pagination.pageSize);
    } catch {
      message.error('Gagal menghapus transaksi');
    }
  };

  const handleFormOk = async (values) => {
    try {
      if (editRecord) {
        await transactionService.update(editRecord.id, values);
        message.success('Transaksi berhasil diperbarui');
      } else {
        await transactionService.create(values);
        message.success('Transaksi berhasil ditambahkan');
      }
      setModalOpen(false);
      fetchTransactions(pagination.current, pagination.pageSize);
    } catch (err) {
      message.error(err.response?.data?.message || 'Terjadi kesalahan');
      throw err;
    }
  };

  const handleSearch = (value) => {
    setFilters((prev) => ({ ...prev, search: value || undefined }));
  };

  const handleFilterChange = (key, value) => {
    setFilters((prev) => ({ ...prev, [key]: value || undefined }));
    setPagination((prev) => ({ ...prev, current: 1 }));
  };

  const columns = [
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
            <Text strong style={{ fontSize: 13, display: 'block' }}>
              {record.keterangan || record.category?.nama_kategori || 'Transaksi'}
            </Text>
            <Text style={{ color: 'var(--text-muted)', fontSize: 11 }}>
              {record.category?.nama_kategori || '-'}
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
          fontWeight: 700, fontSize: 11,
        }}>
          {cat.nama_kategori}
        </Tag>
      ) : '-',
    },
    {
      title: 'Tipe',
      dataIndex: 'tipe',
      key: 'tipe',
      render: (tipe) => (
        <span className={`badge ${tipe === 'income' ? 'badge-success' : 'badge-danger'}`}>
          {tipe === 'income' ? '↑ IN' : '↓ OUT'}
        </span>
      ),
    },
    {
      title: 'Jumlah',
      dataIndex: 'nominal',
      key: 'nominal',
      align: 'right',
      render: (val, record) => (
        <span style={{
          color: record.tipe === 'income' ? 'var(--retro-green)' : 'var(--retro-red)',
          fontWeight: 700, fontFamily: 'var(--font)', fontSize: 13,
        }}>
          {record.tipe === 'income' ? '+' : '-'} {formatRupiah(val)}
        </span>
      ),
    },
    {
      title: 'Aksi',
      key: 'action',
      width: 100,
      align: 'center',
      render: (_, record) => (
        <Space size={6}>
          <button className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => handleEdit(record)}>
            <EditOutlined style={{ fontSize: 12 }} />
          </button>
          <Popconfirm title="Hapus transaksi ini?" onConfirm={() => handleDelete(record.id)} okText="Ya" cancelText="Tidak">
            <button className="icon-btn" style={{ width: 28, height: 28, color: 'var(--retro-red)' }}>
              <DeleteOutlined style={{ fontSize: 12 }} />
            </button>
          </Popconfirm>
        </Space>
      ),
    },
  ];

  return (
    <div className="anim-fade-up">
      {/* Header */}
      <div className="page-header">
        <div>
          <div className="page-title">Transaksi</div>
          <div className="page-subtitle">Kelola semua riwayat pemasukan dan pengeluaranmu</div>
        </div>
        <button className="btn btn-primary" onClick={handleAdd}>
          <PlusOutlined /> Tambah
        </button>
      </div>

      {/* Filters */}
      <div className="card" style={{ marginBottom: 16, padding: '14px 16px' }}>
        <Row gutter={[10, 10]} align="middle">
          <Col xs={24} sm={8}>
            <Input
              placeholder="Cari transaksi..."
              prefix={<SearchOutlined style={{ color: 'var(--text-muted)' }} />}
              value={searchText}
              onChange={(e) => setSearchText(e.target.value)}
              onPressEnter={(e) => handleSearch(e.target.value)}
              allowClear
              onClear={() => { setSearchText(''); handleSearch(''); }}
              style={{ height: 36 }}
            />
          </Col>
          <Col xs={24} sm={4}>
            <Select
              placeholder="Kategori"
              allowClear
              style={{ width: '100%' }}
              value={filters.category_id}
              onChange={(val) => handleFilterChange('category_id', val)}
              options={categories.map((c) => ({ value: c.id, label: c.nama_kategori }))}
              suffixIcon={<FilterOutlined style={{ color: 'var(--text-muted)' }} />}
            />
          </Col>
          <Col xs={24} sm={4}>
            <Select
              placeholder="Tipe"
              allowClear
              style={{ width: '100%' }}
              value={filters.tipe}
              onChange={(val) => handleFilterChange('tipe', val)}
              options={[
                { value: 'income', label: '↑ Income' },
                { value: 'expense', label: '↓ Expense' },
              ]}
            />
          </Col>
          <Col xs={24} sm={8}>
            <RangePicker
              style={{ width: '100%' }}
              suffixIcon={<CalendarOutlined style={{ color: 'var(--text-muted)' }} />}
              onChange={(dates) => {
                if (dates) {
                  handleFilterChange('date_from', dates[0].format('YYYY-MM-DD'));
                  handleFilterChange('date_to', dates[1].format('YYYY-MM-DD'));
                } else {
                  handleFilterChange('date_from', undefined);
                  handleFilterChange('date_to', undefined);
                }
              }}
            />
          </Col>
        </Row>
      </div>

      {/* Table */}
      <div className="card" style={{ padding: '4px 16px' }}>
        <Table
          dataSource={transactions}
          columns={columns}
          rowKey="id"
          loading={loading}
          pagination={pagination}
          scroll={{ x: 'max-content' }}
          onChange={handleTableChange}
          size="middle"
        />
      </div>

      <TransactionForm
        open={modalOpen}
        onCancel={() => setModalOpen(false)}
        onOk={handleFormOk}
        initialValues={editRecord}
        isEdit={!!editRecord}
      />
    </div>
  );
};

export default Transactions;
