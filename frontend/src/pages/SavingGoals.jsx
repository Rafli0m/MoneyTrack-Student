import { useEffect, useState, useCallback } from 'react';
import { Row, Col, Button, Modal, Form, Input, InputNumber, DatePicker, Space, Popconfirm, message, Alert } from 'antd';
import { Plus, Pencil, Trash2, TrendingUp, TrendingDown, Trophy, PiggyBank, Clock, Target } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import savingGoalService from '../services/savingGoalService';
import authService from '../services/authService';
import { useAuth } from '../context/AuthContext';
import dayjs from 'dayjs';
import { formatRupiah } from '../utils/format';

const GoalCard = ({ goal, onEdit, onDelete, onAdjust }) => {
  const targetVal = parseFloat(goal.target_nominal || 0);
  const savedVal = parseFloat(goal.terkumpul_nominal || 0);
  const percent = targetVal > 0 ? Math.min(100, Math.round((savedVal / targetVal) * 100)) : 0;
  const isAchieved = goal.status === 'achieved';
  const daysLeft = dayjs(goal.target_tanggal).startOf('day').diff(dayjs().startOf('day'), 'day');

  return (
    <div className="goal-card">
      {/* Header */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 12 }}>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{
            fontFamily: 'var(--font-pixel)', fontSize: 20,
            color: 'var(--text-primary)', marginBottom: 4, lineHeight: 1.2,
            textTransform: 'uppercase',
          }}>
            {goal.nama_goal}
          </div>
          <span className={`badge ${isAchieved ? 'badge-success' : 'badge-violet'}`}>
            {isAchieved ? 'DONE!' : 'SAVING'}
          </span>
        </div>
        <div style={{ display: 'flex', gap: 4, flexShrink: 0, marginLeft: 8 }}>
          <button className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => onEdit(goal)}>
            <Pencil size={12} />
          </button>
          <Popconfirm title="Hapus target ini?" onConfirm={() => onDelete(goal.id)} okText="Ya" cancelText="Batal">
            <button className="icon-btn" style={{ width: 28, height: 28, color: 'var(--retro-red)' }}>
              <Trash2 size={12} />
            </button>
          </Popconfirm>
        </div>
      </div>

      {/* Note */}
      {goal.keterangan && (
        <div style={{
          fontSize: 12, color: 'var(--text-muted)', marginBottom: 12,
          lineHeight: 1.5, fontFamily: 'var(--font)',
          display: '-webkit-box', WebkitLineClamp: 2, WebkitBoxOrient: 'vertical', overflow: 'hidden',
        }}>
          {goal.keterangan}
        </div>
      )}

      {/* Progress */}
      <div style={{ marginBottom: 10 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
          <span style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Progress</span>
          <span style={{
            fontFamily: 'var(--font-pixel)', fontSize: 18,
            color: isAchieved ? 'var(--retro-green)' : 'var(--retro-blue)',
          }}>
            {percent}%
          </span>
        </div>
        <div className="progress-track">
          <div className={`progress-fill ${isAchieved ? 'success' : ''}`} style={{ width: `${percent}%` }} />
        </div>
      </div>

      {/* Nominal */}
      <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
        <div>
          <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Terkumpul</div>
          <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 18, color: isAchieved ? 'var(--retro-green)' : 'var(--retro-blue)' }}>
            {formatRupiah(goal.terkumpul_nominal)}
          </div>
        </div>
        <div style={{ textAlign: 'right' }}>
          <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Target</div>
          <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 18, color: 'var(--text-secondary)' }}>
            {formatRupiah(goal.target_nominal)}
          </div>
        </div>
      </div>

      {/* Days left */}
      <div style={{
        display: 'flex', alignItems: 'center', gap: 6,
        padding: '6px 0', borderTop: '2px dashed var(--retro-gray)',
        marginBottom: 12,
      }}>
        <Clock size={12} color="var(--text-muted)" />
        <span style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)' }}>
          {isAchieved
            ? 'Target selesai!'
            : daysLeft > 0
              ? `${daysLeft} hari tersisa`
              : daysLeft === 0
                ? 'Hari terakhir!'
                : `Terlewat ${Math.abs(daysLeft)} hari`}
        </span>
      </div>

      {/* Action buttons */}
      <div style={{ display: 'flex', gap: 6 }}>
        <button className="btn btn-success btn-sm" style={{ flex: 1, justifyContent: 'center' }} onClick={() => onAdjust(goal, 'add')} disabled={isAchieved}>
          <TrendingUp size={12} /> TABUNG
        </button>
        <button className="btn btn-danger btn-sm" style={{ flex: 1, justifyContent: 'center' }} onClick={() => onAdjust(goal, 'withdraw')} disabled={parseFloat(goal.terkumpul_nominal) <= 0}>
          <TrendingDown size={12} /> TARIK
        </button>
      </div>
    </div>
  );
};

const SavingGoals = () => {
  const { user, updateUser } = useAuth();
  const [goals, setGoals] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [goalModalVisible, setGoalModalVisible] = useState(false);
  const [adjustModalVisible, setAdjustModalVisible] = useState(false);
  const [shareModalVisible, setShareModalVisible] = useState(false);
  const [selectedGoal, setSelectedGoal] = useState(null);
  const [adjustType, setAdjustType] = useState('add');
  const [goalForm] = Form.useForm();
  const [adjustForm] = Form.useForm();
  const [isEditMode, setIsEditMode] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const navigate = useNavigate();

  const streak = user?.saving_streak || 0;

  const fetchGoals = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const data = await savingGoalService.getAll();
      setGoals(data);
    } catch (err) {
      console.error(err);
      setError('Gagal memuat target tabungan.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    const init = async () => {
      await fetchGoals();
      try {
        const freshUser = await authService.getUser();
        if (freshUser) updateUser(freshUser);
      } catch {
        // ignore offline streak refresh error
      }
    };
    init();
  }, [fetchGoals, updateUser]);

  const generateStreakCanvas = async () => {
    await document.fonts.ready;
    const canvas = document.createElement('canvas');
    canvas.width = 640;
    canvas.height = 480;
    const ctx = canvas.getContext('2d');

    // 1. Draw background
    ctx.fillStyle = '#1a1a2e';
    ctx.fillRect(0, 0, 640, 480);

    // 2. Scanline CRT simulation
    ctx.fillStyle = 'rgba(0, 0, 0, 0.15)';
    for (let y = 0; y < 480; y += 4) {
      ctx.fillRect(0, y, 640, 2);
    }

    // 3. Draw outer retro border
    ctx.strokeStyle = '#FFD93D'; // var(--retro-yellow)
    ctx.lineWidth = 8;
    ctx.strokeRect(20, 20, 600, 440);

    ctx.strokeStyle = '#000000'; // black thin border
    ctx.lineWidth = 2;
    ctx.strokeRect(26, 26, 588, 428);

    // 4. Header Text
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = '#FFD93D';
    ctx.font = '36px "VT323", monospace';
    ctx.fillText('MONEYTRACK SYSTEM', 320, 70);

    // Dashed divider line under header
    ctx.strokeStyle = '#FFD93D';
    ctx.lineWidth = 3;
    ctx.setLineDash([10, 8]);
    ctx.beginPath();
    ctx.moveTo(60, 110);
    ctx.lineTo(580, 110);
    ctx.stroke();
    ctx.setLineDash([]); // Reset line dash

    // 5. Fire Emoji and Streak count (with shadow)
    ctx.shadowColor = '#000000';
    ctx.shadowOffsetX = 4;
    ctx.shadowOffsetY = 4;
    ctx.shadowBlur = 0;

    ctx.font = '80px "VT323", monospace';
    ctx.fillStyle = '#FF8C42'; // var(--retro-orange)
    ctx.fillText(`🔥 ${streak} HARI`, 320, 205);

    // Reset shadow
    ctx.shadowColor = 'transparent';
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = 0;
    ctx.shadowBlur = 0;

    // 6. Subtitle "SAVING STREAK ACTIVE!"
    ctx.font = '28px "VT323", monospace';
    ctx.fillStyle = '#FFFFFF';
    ctx.fillText('SAVING STREAK ACTIVE!', 320, 290);

    // 7. Quote Box Background
    ctx.fillStyle = 'rgba(255, 255, 255, 0.05)';
    ctx.fillRect(60, 340, 520, 75);
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.15)';
    ctx.lineWidth = 2;
    ctx.strokeRect(60, 340, 520, 75);

    // 8. Quote Text
    ctx.font = 'italic 14px "Space Mono", "Courier New", monospace';
    ctx.fillStyle = '#C0C0D0';
    ctx.fillText('"Satu koin sehari, langkah nyata menuju masa depan yang mandiri."', 320, 378);

    return canvas;
  };

  const getCanvasBlob = (canvas) => {
    return new Promise((resolve) => {
      canvas.toBlob((blob) => resolve(blob), 'image/png');
    });
  };

  const handleDownloadStreakImage = async () => {
    try {
      message.loading({ content: 'Membuat foto streak...', key: 'generating_streak' });
      const canvas = await generateStreakCanvas();
      const dataUrl = canvas.toDataURL('image/png');
      const link = document.createElement('a');
      link.href = dataUrl;
      link.download = `MoneyTrack_Streak_${streak}_Hari.png`;
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      message.success({ content: 'Foto streak berhasil diunduh!', key: 'generating_streak' });
    } catch (err) {
      console.error(err);
      message.error({ content: 'Gagal mengunduh foto streak.', key: 'generating_streak' });
    }
  };

  const handleShareWhatsAppImage = async () => {
    try {
      message.loading({ content: 'Menyiapkan bagikan foto...', key: 'generating_streak' });
      const canvas = await generateStreakCanvas();
      const blob = await getCanvasBlob(canvas);

      if (!blob) {
        throw new Error('Blob generation failed');
      }

      const file = new File([blob], `MoneyTrack_Streak_${streak}_Hari.png`, { type: 'image/png' });
      const text = `Hari ini aku menabung lagi di MoneyTrack! Streak menabungku sekarang 🔥 ${streak} Hari berturut-turut! Yuk, mulai kelola keuanganmu secara mandiri! 💰✨`;

      const shareData = {
        files: [file],
        title: 'Streak Menabung MoneyTrack',
        text: text,
      };

      message.destroy('generating_streak');

      if (navigator.canShare && navigator.canShare(shareData)) {
        await navigator.share(shareData);
      } else {
        // Fallback: download image and copy text
        const dataUrl = canvas.toDataURL('image/png');
        const link = document.createElement('a');
        link.href = dataUrl;
        link.download = `MoneyTrack_Streak_${streak}_Hari.png`;
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);

        await navigator.clipboard.writeText(text);

        Modal.success({
          title: 'Bagi Foto ke WhatsApp (Desktop/Fallback)',
          content: (
            <div style={{ fontFamily: 'var(--font)' }}>
              <p>Browser Anda tidak mendukung fitur berbagi file secara langsung. Kami telah menyiapkan fallback otomatis:</p>
              <ol style={{ paddingLeft: 20 }}>
                <li>Foto streak Anda telah berhasil diunduh ke folder Unduhan Anda.</li>
                <li>Teks deskripsi status telah disalin ke clipboard Anda.</li>
                <li>Silakan pilih kontak/grup WhatsApp, lampirkan foto yang baru diunduh, lalu paste (Ctrl+V) teks deskripsi status Anda!</li>
              </ol>
            </div>
          ),
          okText: 'BUKA WHATSAPP',
          onOk: () => {
            const urlEncodedText = encodeURIComponent(text);
            window.open(`https://api.whatsapp.com/send?text=${urlEncodedText}`, '_blank', 'noopener,noreferrer');
          }
        });
      }
    } catch (err) {
      console.error(err);
      message.error({ content: 'Gagal membagikan foto streak.', key: 'generating_streak' });
    }
  };

  const handleOpenAddModal = () => { setIsEditMode(false); goalForm.resetFields(); setGoalModalVisible(true); };

  const handleOpenEditModal = (goal) => {
    setIsEditMode(true);
    setSelectedGoal(goal);
    goalForm.setFieldsValue({
      nama_goal: goal.nama_goal, target_nominal: goal.target_nominal,
      terkumpul_nominal: goal.terkumpul_nominal, target_tanggal: dayjs(goal.target_tanggal),
      keterangan: goal.keterangan,
    });
    setGoalModalVisible(true);
  };

  const handleGoalSubmit = async (values) => {
    if (submitting) return;
    setSubmitting(true);
    try {
      const payload = { ...values, target_tanggal: values.target_tanggal.format('YYYY-MM-DD') };
      if (isEditMode && selectedGoal) {
        const { terkumpul_nominal: _ignored, ...updatePayload } = payload;
        void _ignored;
        await savingGoalService.update(selectedGoal.id, updatePayload);
        message.success('Target berhasil diperbarui!');
      } else {
        await savingGoalService.create(payload);
        message.success('Target tabungan baru berhasil dibuat!');
        if (values.terkumpul_nominal > 0) {
          const updatedUser = await authService.getUser();
          updateUser(updatedUser);
        }
      }
      setGoalModalVisible(false);
      fetchGoals();
    } catch (err) {
      message.error(err?.response?.data?.message || 'Gagal menyimpan target tabungan');
    } finally {
      setSubmitting(false);
    }
  };

  const handleOpenAdjustModal = (goal, type) => {
    setSelectedGoal(goal); setAdjustType(type); adjustForm.resetFields(); setAdjustModalVisible(true);
  };

  const handleAdjustSubmit = async (values) => {
    if (submitting) return;
    setSubmitting(true);
    try {
      if (adjustType === 'add') {
        const result = await savingGoalService.addFunds(selectedGoal.id, values.nominal);
        const updatedUser = await authService.getUser();
        updateUser(updatedUser);
        if (result.status === 'achieved' && selectedGoal.status !== 'achieved') {
          Modal.success({
            title: 'TARGET TERCAPAI!',
            content: (
              <div style={{ textAlign: 'center', marginTop: 12 }}>
                <img src="/images/trophy.png" alt="Trophy" style={{ width: 64, height: 64, margin: '0 auto 12px', objectFit: 'contain', mixBlendMode: 'multiply' }} />
                <p style={{ fontSize: 13, color: 'var(--text-secondary)', lineHeight: 1.6 }}>
                  Selamat! Tabunganmu untuk <strong>"{selectedGoal.nama_goal}"</strong> senilai{' '}
                  <strong>{formatRupiah(selectedGoal.target_nominal)}</strong> telah terkumpul!
                </p>
              </div>
            ),
            okText: 'YEAY!',
          });
        } else {
          message.success(`Berhasil menabung ${formatRupiah(values.nominal)}!`);
        }
      } else {
        await savingGoalService.withdrawFunds(selectedGoal.id, values.nominal);
        message.success(`Berhasil menarik ${formatRupiah(values.nominal)}.`);
      }
      setAdjustModalVisible(false);
      fetchGoals();
    } catch (err) {
      const apiErr = err?.response?.data?.errors?.nominal?.[0] || err?.response?.data?.message;
      message.error(apiErr || 'Gagal menyesuaikan saldo tabungan');
    } finally {
      setSubmitting(false);
    }
  };

  const handleDeleteGoal = async (id) => {
    try {
      await savingGoalService.delete(id);
      message.success('Target tabungan berhasil dihapus');
      fetchGoals();
    } catch {
      message.error('Gagal menghapus target tabungan');
    }
  };

  if (loading && goals.length === 0) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', minHeight: '60vh', gap: 16 }}>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 24, color: 'var(--text-primary)' }}>LOADING...</div>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-blue)', animation: 'blink 1s step-end infinite' }}>▌</div>
      </div>
    );
  }

  const activeGoals = goals.filter(g => g.status !== 'achieved');
  const totalGoals = activeGoals.length;
  const achieved = goals.filter(g => g.status === 'achieved').length;
  const totalSaved = activeGoals.reduce((acc, g) => acc + parseFloat(g.terkumpul_nominal || 0), 0);

  return (
    <div>
      <div className="page-header">
        <div>
          <div className="page-title">Celengan Impian</div>
          <div className="page-subtitle">Tentukan target dan mulai sisihkan uangmu!</div>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button className="btn btn-secondary" onClick={() => navigate('/savings-history')}>
            📜 RIWAYAT
          </button>
          <button className="btn btn-primary" onClick={handleOpenAddModal}>
            <Plus size={14} /> BUAT TARGET
          </button>
        </div>
      </div>

      {/* Stats */}
      <Row gutter={[12, 12]} style={{ marginBottom: 20 }}>
        {/* Streak Card */}
        <Col xs={24} sm={12} md={6} className="anim-fade-up anim-d1">
          <div className="stat-card" style={{ display: 'flex', flexDirection: 'column', height: '100%', justifyContent: 'space-between' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 12 }}>
              <div className="stat-card__icon" style={{ background: streak > 0 ? 'var(--retro-yellow)' : 'var(--retro-gray-light)', marginBottom: 0 }}>
                <span style={{ fontSize: 20 }}>{streak > 0 ? '🔥' : '❄️'}</span>
              </div>
              {streak > 0 && (
                <button
                  onClick={() => setShareModalVisible(true)}
                  className="btn btn-sm btn-primary"
                  style={{ fontSize: 10, height: 26, padding: '0 8px', fontFamily: 'var(--font)' }}
                >
                  BAGIKAN
                </button>
              )}
            </div>
            <div>
              <div className="stat-card__label">Streak Menabung</div>
              <div className="stat-card__value" style={{ fontSize: 20, color: streak > 0 ? 'var(--retro-orange)' : 'var(--text-muted)' }}>
                {streak > 0 ? `${streak} HARI` : 'BELUM AKTIF'}
              </div>
            </div>
          </div>
        </Col>

        {[
          { label: 'Total Target', value: totalGoals, icon: Target, bg: '#E3F2FD' },
          { label: 'Tercapai', value: achieved, icon: Trophy, bg: '#E8F5E9' },
          { label: 'Terkumpul', value: formatRupiah(totalSaved), icon: PiggyBank, bg: '#FFF3E0' },
        ].map((s, i) => (
          <Col xs={24} sm={12} md={6} key={s.label} className={`anim-fade-up anim-d${i + 2}`}>
            <div className="stat-card" style={{ display: 'flex', flexDirection: 'column', height: '100%', justifyContent: 'space-between' }}>
              <div className="stat-card__icon" style={{ background: s.bg, marginBottom: 12 }}>
                <s.icon size={18} color="var(--retro-black)" />
              </div>
              <div>
                <div className="stat-card__label">{s.label}</div>
                <div className="stat-card__value" style={{ fontSize: 20 }}>{s.value}</div>
              </div>
            </div>
          </Col>
        ))}
      </Row>

      {error && <Alert message={error} type="error" showIcon style={{ marginBottom: 20 }} />}

      {/* Goal Cards */}
      {goals.filter(g => g.status !== 'achieved').length > 0 ? (
        <Row gutter={[12, 12]}>
          {goals.filter(g => g.status !== 'achieved').map((goal, index) => (
            <Col xs={24} sm={12} lg={8} key={goal.id} className={`anim-fade-up anim-d${(index % 4) + 1}`}>
              <GoalCard goal={goal} onEdit={handleOpenEditModal} onDelete={handleDeleteGoal} onAdjust={handleOpenAdjustModal} />
            </Col>
          ))}
        </Row>
      ) : (
        <div className="card">
          <div className="empty-state">
            <img src="/images/piggy.png" alt="Piggy Bank" style={{ width: 64, height: 64, margin: '0 auto 12px', objectFit: 'contain', mixBlendMode: 'multiply' }} />
            <div className="empty-state-title">Belum Ada Celengan Aktif</div>
            <div className="empty-state-sub">Buat target tabungan barumu untuk memulai!</div>
            <button className="btn btn-primary" onClick={handleOpenAddModal}>
              <Plus size={14} /> MULAI CELENGAN
            </button>
          </div>
        </div>
      )}

      {/* Goal Form Modal */}
      <Modal title={isEditMode ? 'Ubah Target' : 'Buat Target Baru'} open={goalModalVisible} onCancel={() => setGoalModalVisible(false)} footer={null} destroyOnClose width={460}>
        <Form form={goalForm} layout="vertical" onFinish={handleGoalSubmit} requiredMark={false} style={{ marginTop: 12 }}>
          <Form.Item name="nama_goal" label="Nama Target" rules={[{ required: true, message: 'Wajib diisi' }]}>
            <Input placeholder="Contoh: Laptop, Buku" />
          </Form.Item>
          <Row gutter={12}>
            <Col span={12}>
              <Form.Item name="target_nominal" label="Target (Rp)" rules={[{ required: true, message: 'Wajib diisi' }]}>
                <InputNumber style={{ width: '100%' }} min={1} placeholder="1.000.000" formatter={(v) => `${v}`.replace(/\B(?=(\d{3})+(?!\d))/g, '.')} parser={(v) => v.replace(/\./g, '')} />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item name="terkumpul_nominal" label="Awal (Rp)" initialValue={0}>
                <InputNumber style={{ width: '100%' }} min={0} placeholder="0" formatter={(v) => `${v}`.replace(/\B(?=(\d{3})+(?!\d))/g, '.')} parser={(v) => (v ? `${v}`.replace(/\./g, '') : '')} disabled={isEditMode} />
              </Form.Item>
            </Col>
          </Row>
          <Form.Item name="target_tanggal" label="Tanggal Target" rules={[{ required: true, message: 'Wajib diisi' }]}>
            <DatePicker style={{ width: '100%' }} disabledDate={(c) => c && c < dayjs().startOf('day')} />
          </Form.Item>
          <Form.Item name="keterangan" label="Catatan">
            <Input.TextArea rows={2} placeholder="Catatan opsional..." />
          </Form.Item>
          <Form.Item style={{ marginBottom: 0, textAlign: 'right' }}>
            <Space>
              <Button onClick={() => setGoalModalVisible(false)} disabled={submitting}>Batal</Button>
              <Button type="primary" htmlType="submit" loading={submitting}>SIMPAN</Button>
            </Space>
          </Form.Item>
        </Form>
      </Modal>

      {/* Adjust Modal */}
      <Modal title={adjustType === 'add' ? `Tambah Dana` : `Tarik Uang`} open={adjustModalVisible} onCancel={() => setAdjustModalVisible(false)} footer={null} destroyOnClose width={380}>
        <div style={{
          textAlign: 'center', marginBottom: 16, padding: 12,
          background: 'var(--retro-gray-light)', border: '2px solid var(--retro-black)',
        }}>
          <span style={{ fontSize: 12, color: 'var(--text-secondary)', fontFamily: 'var(--font)' }}>
            Saldo Saat Ini:{' '}
            <strong style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-blue)' }}>
              {formatRupiah(selectedGoal?.terkumpul_nominal || 0)}
            </strong>
          </span>
        </div>
        <Form form={adjustForm} layout="vertical" onFinish={handleAdjustSubmit} style={{ marginTop: 8 }}>
          <Form.Item name="nominal" label="Nominal (Rp)" rules={[
            { required: true, message: 'Wajib diisi' },
            () => ({
              validator(_, value) {
                if (!value) return Promise.resolve();
                if (adjustType === 'withdraw' && value > parseFloat(selectedGoal?.terkumpul_nominal || 0)) {
                  return Promise.reject(new Error('Melebihi saldo!'));
                }
                return Promise.resolve();
              },
            }),
          ]}>
            <InputNumber style={{ width: '100%' }} min={1} autoFocus placeholder="50.000" formatter={(v) => `${v}`.replace(/\B(?=(\d{3})+(?!\d))/g, '.')} parser={(v) => (v ? `${v}`.replace(/\./g, '') : '')} />
          </Form.Item>
          <Form.Item style={{ marginBottom: 0, textAlign: 'right' }}>
            <Space>
              <Button onClick={() => setAdjustModalVisible(false)} disabled={submitting}>Batal</Button>
              <Button type="primary" htmlType="submit" loading={submitting} style={{
                background: adjustType === 'add' ? 'var(--retro-green)' : 'var(--retro-red)',
                borderColor: adjustType === 'add' ? 'var(--retro-green)' : 'var(--retro-red)',
                color: 'white',
              }}>
                {adjustType === 'add' ? 'SETOR' : 'TARIK'}
              </Button>
            </Space>
          </Form.Item>
        </Form>
      </Modal>

      {/* ── SHARE STREAK MODAL (SHARE_STREAK.EXE) ── */}
      <Modal
        title={<span style={{ fontFamily: 'var(--font-pixel)', textTransform: 'uppercase', fontSize: 16 }}>🔥 SHARE_STREAK.EXE</span>}
        open={shareModalVisible}
        onCancel={() => setShareModalVisible(false)}
        footer={[
          <button key="close" className="btn btn-secondary" onClick={() => setShareModalVisible(false)}>
            TUTUP
          </button>
        ]}
        width={420}
        destroyOnClose
      >
        <div style={{ textAlign: 'center', padding: '16px 0 8px' }}>
          {/* Retro Arcade Share Card Preview */}
          <div style={{
            background: 'var(--retro-dark)',
            color: 'var(--retro-yellow)',
            border: '4px solid var(--retro-black)',
            padding: '20px 16px',
            fontFamily: 'var(--font-pixel)',
            display: 'inline-block',
            width: '100%',
            maxWidth: 320,
            textAlign: 'center',
            boxShadow: 'var(--shadow-raised)',
            marginBottom: 20,
            position: 'relative',
          }}>
            {/* Scanline CRT simulation */}
            <div style={{
              position: 'absolute', inset: 0,
              background: 'linear-gradient(rgba(18,16,16,0) 50%, rgba(0,0,0,0.25) 50%)',
              backgroundSize: '100% 4px', pointerEvents: 'none', opacity: 0.15
            }} />

            <div style={{ fontSize: 24, letterSpacing: 1, textTransform: 'uppercase', borderBottom: '2px dashed var(--retro-yellow)', paddingBottom: 8, marginBottom: 12 }}>
              MONEYTRACK SYSTEM
            </div>

            <div style={{ fontSize: 50, color: 'var(--retro-orange)', margin: '10px 0', textShadow: '2px 2px 0px #000' }}>
              🔥 {streak} HARI
            </div>

            <div style={{ fontSize: 18, color: 'white', letterSpacing: 0.5, marginBottom: 14 }}>
              SAVING STREAK ACTIVE!
            </div>

            <div style={{ fontFamily: 'var(--font)', fontSize: 10, color: 'var(--retro-gray)', fontStyle: 'italic', lineHeight: 1.4 }}>
              "Satu koin sehari, langkah nyata menuju masa depan yang mandiri."
            </div>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: 10, maxWidth: 320, margin: '0 auto' }}>
            <button
              className="btn btn-primary"
              style={{ width: '100%', display: 'flex', gap: 8, justifyContent: 'center' }}
              onClick={handleDownloadStreakImage}
            >
              📸 UNDUH FOTO STREAK
            </button>
            <button
              className="btn btn-success"
              style={{ width: '100%', display: 'flex', gap: 8, justifyContent: 'center', color: 'white' }}
              onClick={handleShareWhatsAppImage}
            >
              BAGIKAN
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
};

export default SavingGoals;
