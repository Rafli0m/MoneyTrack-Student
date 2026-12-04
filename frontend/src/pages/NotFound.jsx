import { useNavigate } from 'react-router-dom';
import { Home } from 'lucide-react';

const NotFound = () => {
  const navigate = useNavigate();

  return (
    <div style={{
      minHeight: '100vh',
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      padding: 24,
      background: 'var(--bg-root)',
    }}>
      <div className="card" style={{ maxWidth: 460, width: '100%', textAlign: 'center', padding: 32 }}>
        <div style={{
          display: 'inline-block',
          padding: '4px 12px',
          background: 'var(--retro-red)',
          color: '#fff',
          border: '2px solid var(--retro-black)',
          fontFamily: 'var(--font-pixel)',
          fontSize: 16,
          marginBottom: 16,
        }}>
          ERROR_404.EXE
        </div>
        <div style={{
          fontFamily: 'var(--font-pixel)',
          fontSize: 64,
          lineHeight: 1,
          color: 'var(--text-primary)',
          marginBottom: 12,
        }}>
          404
        </div>
        <div style={{
          fontFamily: 'var(--font-pixel)',
          fontSize: 22,
          color: 'var(--text-primary)',
          marginBottom: 8,
        }}>
          HALAMAN TIDAK DITEMUKAN
        </div>
        <p style={{
          fontFamily: 'var(--font)',
          fontSize: 13,
          color: 'var(--text-secondary)',
          marginBottom: 24,
          lineHeight: 1.6,
        }}>
          Alamat yang kamu tuju tidak tersedia atau sudah dipindahkan.
        </p>
        <button className="btn btn-primary" onClick={() => navigate('/')}>
          <Home size={14} /> KEMBALI KE DASHBOARD
        </button>
      </div>
    </div>
  );
};

export default NotFound;
