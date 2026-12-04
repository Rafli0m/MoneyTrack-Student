import { useEffect, useState } from 'react';
import { Row, Col, Popconfirm, message, Alert } from 'antd';
import { Trash2, Trophy, ArrowLeft } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import savingGoalService from '../services/savingGoalService';
import dayjs             from 'dayjs';

const formatRupiah = (value) =>
  new Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', minimumFractionDigits: 0 }).format(value ?? 0);

const HistoryGoalCard = ({ goal, onDelete }) => {
  // Format completed date from updated_at, using indonesian locale or fallback format
  const completedDate = dayjs(goal.updated_at).format('DD MMMM YYYY');

  return (
    <div className="goal-card" style={{ border: '3px solid var(--retro-black)', background: '#FFFDF5', boxShadow: 'var(--shadow-raised-sm)' }}>
      {/* Header */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 12 }}>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{
            fontFamily: 'var(--font-pixel)', fontSize: 20,
            color: 'var(--retro-green)', marginBottom: 4, lineHeight: 1.2,
            textTransform: 'uppercase',
          }}>
            {goal.nama_goal}
          </div>
          <span className="badge badge-success">
            TERCAPAI!
          </span>
        </div>
        <div style={{ display: 'flex', gap: 4, flexShrink: 0, marginLeft: 8 }}>
          <Popconfirm title="Hapus riwayat ini?" onConfirm={() => onDelete(goal.id)} okText="Ya" cancelText="Batal">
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

      {/* Progress Bar (Always 100%) */}
      <div style={{ marginBottom: 10 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
          <span style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Progress</span>
          <span style={{
            fontFamily: 'var(--font-pixel)', fontSize: 18,
            color: 'var(--retro-green)',
          }}>
            100%
          </span>
        </div>
        <div className="progress-track">
          <div className="progress-fill success" style={{ width: '100%' }} />
        </div>
      </div>

      {/* Nominal details */}
      <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
        <div>
          <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Dana Terkumpul</div>
          <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 18, color: 'var(--retro-green)' }}>
            {formatRupiah(goal.target_nominal)}
          </div>
        </div>
        <div style={{ textAlign: 'right' }}>
          <div style={{ fontSize: 10, color: 'var(--text-muted)', fontFamily: 'var(--font)', textTransform: 'uppercase' }}>Tanggal Selesai</div>
          <div style={{ fontFamily: 'var(--font)', fontSize: 11, fontWeight: 700, color: 'var(--text-secondary)' }}>
            {completedDate}
          </div>
        </div>
      </div>

      {/* Decorative footer label */}
      <div style={{
        display: 'flex', alignItems: 'center', gap: 6,
        padding: '8px 0 0', borderTop: '2px dashed var(--retro-green)',
        marginTop: 12, color: 'var(--retro-green)', fontFamily: 'var(--font)', fontSize: 11,
        fontWeight: 700,
      }}>
        <Trophy size={12} />
        <span>CELENGAN BERHASIL DISELESAIKAN!</span>
      </div>
    </div>
  );
};

const SavingGoalsHistory = () => {
  const [goals, setGoals] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const navigate = useNavigate();

  useEffect(() => {
    fetchHistoryGoals();
  }, []);

  const fetchHistoryGoals = async () => {
    setLoading(true);
    setError('');
    try {
      const data = await savingGoalService.getAll();
      // Only keep achieved goals
      const achievedGoals = data.filter(g => g.status === 'achieved');
      setGoals(achievedGoals);
    } catch (err) {
      console.error(err);
      setError('Gagal memuat riwayat celengan.');
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteGoal = async (id) => {
    try {
      await savingGoalService.delete(id);
      message.success('Riwayat celengan berhasil dihapus');
      fetchHistoryGoals();
    } catch {
      message.error('Gagal menghapus riwayat celengan');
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

  return (
    <div>
      <div className="page-header">
        <div>
          <div className="page-title">Riwayat Celengan</div>
          <div className="page-subtitle">Daftar impian dan celengan yang telah sukses kamu capai!</div>
        </div>
        <button className="btn btn-secondary" onClick={() => navigate('/savings')}>
          <ArrowLeft size={14} /> KEMBALI
        </button>
      </div>

      {error && <Alert message={error} type="error" showIcon style={{ marginBottom: 20 }} />}

      {goals.length > 0 ? (
        <Row gutter={[12, 12]}>
          {goals.map((goal, index) => (
            <Col xs={24} sm={12} lg={8} key={goal.id} className={`anim-fade-up anim-d${(index % 4) + 1}`}>
              <HistoryGoalCard goal={goal} onDelete={handleDeleteGoal} />
            </Col>
          ))}
        </Row>
      ) : (
        <div className="card">
          <div className="empty-state">
            <div style={{ display: 'inline-flex', padding: 12, background: 'var(--retro-yellow)', border: '3px solid var(--retro-black)', boxShadow: 'var(--shadow-raised-sm)', marginBottom: 16 }}>
              <Trophy size={32} color="var(--retro-black)" />
            </div>
            <div className="empty-state-title">Belum Ada Riwayat</div>
            <div className="empty-state-sub">Celengan yang sudah terkumpul 100% akan masuk ke halaman ini. Ayo semangat menabung!</div>
            <button className="btn btn-primary" onClick={() => navigate('/savings')}>
              ▶ MENABUNG SEKARANG
            </button>
          </div>
        </div>
      )}
    </div>
  );
};

export default SavingGoalsHistory;
