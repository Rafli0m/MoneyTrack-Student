import { useEffect, useState } from 'react';
import { Row, Col, Modal, Form, Input, ColorPicker, Space, Popconfirm, message, Spin } from 'antd';
import { Plus, Pencil, Trash2, Tag, Hash } from 'lucide-react';
import categoryService from '../services/categoryService';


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

const Categories = () => {
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [editRecord, setEditRecord] = useState(null);
  const [form] = Form.useForm();
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => { fetchCategories(); }, []);

  const fetchCategories = async () => {
    setLoading(true);
    try {
      const data = await categoryService.getAll();
      setCategories(data);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const handleAdd = () => {
    setEditRecord(null);
    form.resetFields();
    form.setFieldsValue({ color: '#4A90D9' });
    setModalOpen(true);
  };

  const handleEdit = (category) => {
    setEditRecord(category);
    form.setFieldsValue({
      nama_kategori: category.nama_kategori,
      icon: category.icon,
      color: category.color,
    });
    setModalOpen(true);
  };

  const handleDelete = async (id) => {
    try {
      await categoryService.delete(id);
      message.success('Kategori berhasil dihapus');
      fetchCategories();
    } catch (err) {
      message.error(err.response?.data?.message || 'Gagal menghapus kategori');
    }
  };

  const handleFormOk = async () => {
    try {
      const values = await form.validateFields();
      setSubmitting(true);
      if (typeof values.color === 'object') {
        values.color = values.color.toHexString();
      }
      if (editRecord) {
        await categoryService.update(editRecord.id, values);
        message.success('Kategori berhasil diperbarui');
      } else {
        await categoryService.create(values);
        message.success('Kategori berhasil ditambahkan');
      }
      setModalOpen(false);
      fetchCategories();
    } catch (err) {
      if (err.errorFields) return;
      message.error(err.response?.data?.message || 'Terjadi kesalahan');
    } finally {
      setSubmitting(false);
    }
  };

  if (loading) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', minHeight: '60vh', gap: 16 }}>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 24, color: 'var(--text-primary)' }}>LOADING CATEGORIES...</div>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-blue)', animation: 'blink 1s step-end infinite' }}>▌</div>
      </div>
    );
  }

  return (
    <div>
      {/* Header */}
      <div className="page-header">
        <div>
          <div className="page-title">Kategori</div>
          <div className="page-subtitle">Kelola kategori transaksi untuk pengelompokan yang lebih rapi</div>
        </div>
        <button className="btn btn-primary" onClick={handleAdd}>
          <Plus size={14} /> TAMBAH
        </button>
      </div>

      {/* Category Grid */}
      {categories.length === 0 ? (
        <div className="card">
          <div className="empty-state">
            <img src="/images/tag.png" alt="Tag" style={{ width: 64, height: 64, margin: '0 auto 12px', objectFit: 'contain', mixBlendMode: 'multiply' }} />
            <div className="empty-state-title">Belum Ada Kategori</div>
            <div className="empty-state-sub">Buat kategori pertama untuk mengorganisasi transaksimu</div>
            <button className="btn btn-primary" onClick={handleAdd}>
              <Plus size={14} /> BUAT KATEGORI
            </button>
          </div>
        </div>
      ) : (
        <Row gutter={[12, 12]}>
          {categories.map((cat, index) => (
            <Col xs={24} sm={12} md={8} lg={6} key={cat.id} className={`anim-fade-up anim-d${(index % 4) + 1}`}>
              <div className="card card-clickable" style={{ textAlign: 'center', padding: '24px 16px' }}>
                {/* Color box */}
                <div style={{
                  width: 56, height: 56,
                  border: '3px solid var(--retro-black)',
                  background: cat.color,
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  margin: '0 auto 12px',
                  boxShadow: 'var(--shadow-raised-sm)',
                  padding: '6px',
                }}>
                  <img
                    src={getCategoryIcon(cat.nama_kategori)}
                    alt={cat.nama_kategori}
                    style={{ width: '100%', height: '100%', objectFit: 'contain', mixBlendMode: 'multiply' }}
                  />
                </div>

                <div style={{
                  fontFamily: 'var(--font-pixel)', fontSize: 20,
                  color: 'var(--text-primary)', marginBottom: 6,
                  textTransform: 'uppercase',
                }}>
                  {stripEmojis(cat.nama_kategori)}
                </div>
                <div style={{
                  display: 'inline-flex', alignItems: 'center', gap: 4,
                  padding: '2px 8px',
                  border: '2px solid var(--retro-black)',
                  background: 'var(--retro-gray-light)',
                  fontFamily: 'var(--font)', fontSize: 11,
                  fontWeight: 700, color: 'var(--text-secondary)',
                  marginBottom: 14,
                }}>
                  <Hash size={10} />
                  {cat.transactions_count || 0} transaksi
                </div>

                {/* Actions */}
                <div style={{ display: 'flex', gap: 6, justifyContent: 'center' }}>
                  <button className="btn btn-secondary btn-sm" onClick={() => handleEdit(cat)}>
                    <Pencil size={12} /> EDIT
                  </button>
                  <Popconfirm title="Hapus kategori ini?" onConfirm={() => handleDelete(cat.id)} okText="Ya" cancelText="Tidak">
                    <button className="btn btn-danger btn-sm">
                      <Trash2 size={12} /> HAPUS
                    </button>
                  </Popconfirm>
                </div>
              </div>
            </Col>
          ))}
        </Row>
      )}

      {/* Modal */}
      <Modal
        title={editRecord ? 'Edit Kategori' : 'Tambah Kategori'}
        open={modalOpen}
        onCancel={() => setModalOpen(false)}
        onOk={handleFormOk}
        confirmLoading={submitting}
        destroyOnClose
        okText="SIMPAN"
        cancelText="BATAL"
      >
        <Form form={form} layout="vertical" style={{ marginTop: 12 }}>
          <Form.Item name="nama_kategori" label="Nama Kategori" rules={[{ required: true, message: 'Wajib diisi' }]}>
            <Input placeholder="Masukkan nama kategori" />
          </Form.Item>
          <Form.Item name="color" label="Warna">
            <ColorPicker />
          </Form.Item>
          <Form.Item name="icon" label="Icon" hidden>
            <Input />
          </Form.Item>
        </Form>
      </Modal>
    </div>
  );
};

export default Categories;
