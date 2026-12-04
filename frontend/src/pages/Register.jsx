import { useState } from 'react';
import { Form, Input, Button, Alert, message } from 'antd';
import { Mail, Lock, ArrowRight, User } from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { useNavigate } from 'react-router-dom';
import { LoginHeroSvg } from '../components/common/Illustrations';

const Register = () => {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const { register } = useAuth();
  const navigate = useNavigate();

  const onFinish = async (values) => {
    setLoading(true);
    setError('');
    try {
      await register(values.name, values.email, values.password, values.password_confirmation);
      message.success('Registrasi berhasil! Selamat datang.');
      navigate('/');
    } catch (err) {
      const msg =
        err.response?.data?.message ||
        err.response?.data?.errors?.email?.[0] ||
        err.response?.data?.errors?.password?.[0] ||
        'Registrasi gagal. Coba periksa kembali data Anda.';
      setError(msg);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="login-page">
      {/* Floating Stars particles */}
      <div className="floating-star" style={{ top: '20%', left: '8%', fontSize: 24, animationDelay: '0s' }}>★</div>
      <div className="floating-star" style={{ top: '50%', left: '5%', fontSize: 18, animationDelay: '2s' }}>✦</div>
      <div className="floating-star" style={{ top: '80%', left: '10%', fontSize: 20, animationDelay: '4s' }}>★</div>
      <div className="floating-star" style={{ top: '35%', right: '8%', fontSize: 22, animationDelay: '1s' }}>✦</div>
      <div className="floating-star" style={{ top: '70%', right: '12%', fontSize: 18, animationDelay: '3s' }}>★</div>

      {/* Main Unified App Window */}
      <div className="login-window">
        {/* Title Bar */}
        <div style={{
          background: 'linear-gradient(90deg, var(--retro-blue), var(--retro-blue-light))',
          padding: '6px 12px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          borderBottom: '3px solid var(--retro-black)',
        }}>
          <span style={{
            fontFamily: 'var(--font-pixel)',
            fontSize: 18, color: 'white',
            textShadow: '1px 1px 0px rgba(0,0,0,0.3)',
            display: 'flex',
            alignItems: 'center',
            gap: 6
          }}>
            <img src="/images/logo.png" alt="Logo" style={{ width: 18, height: 18, objectFit: 'contain' }} />
            MONEYTRACK_REGISTER.EXE
          </span>
          <div style={{ display: 'flex', gap: 4 }}>
            <div className="retro-titlebar__btn">_</div>
            <div className="retro-titlebar__btn">□</div>
            <div className="retro-titlebar__btn" onClick={() => navigate('/login')}>×</div>
          </div>
        </div>

        <div className="login-window-content">
          <div className="login-form-side">
            <div style={{ textAlign: 'center', marginBottom: 16 }}>
              <h2 style={{
                fontFamily: 'var(--font-pixel)',
                fontSize: 28, color: 'var(--retro-black)',
                textTransform: 'uppercase',
              }}>Daftar Akun</h2>
              <p style={{
                fontFamily: 'var(--font)',
                color: 'var(--text-secondary)',
                fontSize: 12, marginTop: 4,
              }}>Buat akun baru untuk mulai pencatatan keuangan</p>
            </div>

            {error && (
              <Alert
                message={error}
                type="error"
                showIcon
                style={{ marginBottom: 16 }}
              />
            )}

            <Form layout="vertical" onFinish={onFinish} requiredMark={false}>
              <Form.Item
                name="name"
                label="NAMA PENGGUNA"
                rules={[{ required: true, message: 'Masukkan nama lengkap Anda' }]}
              >
                <Input
                  prefix={<User size={14} style={{ color: 'var(--text-muted)', marginRight: 6 }} />}
                  placeholder="Nama Lengkap"
                  style={{ height: 38 }}
                />
              </Form.Item>

              <Form.Item
                name="email"
                label="EMAIL"
                rules={[
                  { required: true, message: 'Masukkan email Anda' },
                  { type: 'email', message: 'Format email tidak valid' }
                ]}
              >
                <Input
                  prefix={<Mail size={14} style={{ color: 'var(--text-muted)', marginRight: 6 }} />}
                  placeholder="email"
                  style={{ height: 38 }}
                />
              </Form.Item>

              <Form.Item
                name="password"
                label="PASSWORD"
                rules={[
                  { required: true, message: 'Masukkan kata sandi' },
                  { min: 6, message: 'Minimal 6 karakter' }
                ]}
              >
                <Input.Password
                  prefix={<Lock size={14} style={{ color: 'var(--text-muted)', marginRight: 6 }} />}
                  placeholder="••••••••"
                  style={{ height: 38 }}
                />
              </Form.Item>

              <Form.Item
                name="password_confirmation"
                label="KONFIRMASI PASSWORD"
                dependencies={['password']}
                rules={[
                  { required: true, message: 'Konfirmasikan kata sandi Anda' },
                  ({ getFieldValue }) => ({
                    validator(_, value) {
                      if (!value || getFieldValue('password') === value) {
                        return Promise.resolve();
                      }
                      return Promise.reject(new Error('Konfirmasi kata sandi tidak cocok!'));
                    },
                  }),
                ]}
              >
                <Input.Password
                  prefix={<Lock size={14} style={{ color: 'var(--text-muted)', marginRight: 6 }} />}
                  placeholder="••••••••"
                  style={{ height: 38 }}
                />
              </Form.Item>

              <Form.Item style={{ marginTop: 20, marginBottom: 12 }}>
                <Button
                  type="primary"
                  htmlType="submit"
                  loading={loading}
                  block
                  style={{ height: 40 }}
                >
                  ▶ DAFTAR SEKARANG
                </Button>
              </Form.Item>
            </Form>

            <div style={{
              marginTop: 16,
              textAlign: 'center',
              fontFamily: 'var(--font)',
              fontSize: 12,
              marginBottom: 16,
            }}>
              Sudah punya akun?{' '}
              <span
                style={{ color: 'var(--retro-blue)', textDecoration: 'underline', cursor: 'pointer', fontWeight: 700 }}
                onClick={() => navigate('/login')}
              >
                Masuk di sini
              </span>
            </div>

            {/* Dashed divider */}
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 16, color: 'var(--text-muted)' }}>
              <div style={{ flex: 1, height: 1, borderTop: '2px dashed var(--retro-gray-dark)' }} />
              <span style={{ fontSize: 10, fontFamily: 'var(--font)', textTransform: 'uppercase', letterSpacing: '0.5px' }}>ATAU DAFTAR DENGAN</span>
              <div style={{ flex: 1, height: 1, borderTop: '2px dashed var(--retro-gray-dark)' }} />
            </div>

            {/* Retro Social Register Buttons */}
            <div style={{ display: 'flex', justifyContent: 'center', gap: 12, marginBottom: 16 }}>
              <button type="button" onClick={() => message.info('Fitur Daftar dengan Google sedang disiapkan!')} className="icon-btn hover-lift" style={{ width: 40, height: 40, background: '#FFF8E7', border: '2px solid var(--retro-black)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                <svg viewBox="0 0 24 24" width="20" height="20" style={{ display: 'block' }}>
                  <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" />
                  <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" />
                  <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z" />
                  <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z" />
                </svg>
              </button>
              <button type="button" onClick={() => message.info('Fitur Daftar dengan GitHub sedang disiapkan!')} className="icon-btn hover-lift" style={{ width: 40, height: 40, background: '#FFF8E7', border: '2px solid var(--retro-black)', color: 'var(--retro-black)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                <svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" style={{ display: 'block' }}>
                  <path d="M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 .405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12" />
                </svg>
              </button>
              <button type="button" onClick={() => message.info('Fitur Daftar dengan Discord sedang disiapkan!')} className="icon-btn hover-lift" style={{ width: 40, height: 40, background: '#FFF8E7', border: '2px solid var(--retro-black)', color: '#5865F2', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                <svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" style={{ display: 'block' }}>
                  <path d="M20.317 4.37a19.791 19.791 0 0 0-4.885-1.515.074.074 0 0 0-.079.037c-.21.375-.444.864-.608 1.25a18.27 18.27 0 0 0-5.487 0 12.64 12.64 0 0 0-.617-1.25.077.077 0 0 0-.079-.037A19.736 19.736 0 0 0 3.677 4.37a.07.07 0 0 0-.032.027C.533 9.046-.32 13.58.099 18.057a.082.082 0 0 0 .031.057 19.9 19.9 0 0 0 5.993 3.03.078.078 0 0 0 .084-.028c.46-.627.87-1.295 1.226-1.994.021-.041.001-.09-.041-.106a13.094 13.094 0 0 1-1.873-.894.077.077 0 0 1-.008-.128c.126-.093.252-.19.372-.287a.075.075 0 0 1 .077-.011c3.92 1.793 8.18 1.793 12.061 0a.073.073 0 0 1 .078.009c.12.099.246.195.373.289a.077.077 0 0 1-.006.127 12.299 12.299 0 0 1-1.873.894.077.077 0 0 0-.041.107c.36.698.77 1.362 1.225 1.993a.076.076 0 0 0 .084.028 19.839 19.839 0 0 0 6.002-3.03.077.077 0 0 0 .032-.054c.5-5.177-.838-9.674-3.549-13.66a.061.061 0 0 0-.031-.03zM8.02 15.33c-1.183 0-2.157-1.085-2.157-2.419 0-1.333.956-2.419 2.156-2.419 1.21 0 2.176 1.096 2.157 2.42 0 1.333-.956 2.418-2.156 2.418zm7.975 0c-1.183 0-2.157-1.085-2.157-2.419 0-1.333.955-2.419 2.156-2.419 1.21 0 2.176 1.096 2.157 2.42 0 1.333-.946 2.418-2.156 2.418z" />
                </svg>
              </button>
            </div>
          </div>

          {/* RIGHT HERO PANEL */}
          <div className="login-hero-side">
            {/* Top Header */}
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', width: '100%', zIndex: 2 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <div style={{
                  width: 30, height: 30,
                  border: '2px solid var(--retro-black)',
                  background: 'var(--retro-white)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  boxShadow: 'var(--shadow-raised-sm)',
                  padding: '2px'
                }}>
                  <img src="/images/logo.png" alt="Logo" style={{ width: '100%', height: '100%', objectFit: 'contain' }} />
                </div>
                <span style={{
                  fontFamily: 'var(--font-pixel)',
                  fontSize: 20,
                  color: 'var(--retro-black)',
                  textTransform: 'uppercase',
                }}>MoneyTrack</span>
              </div>
              <div style={{
                display: 'flex', gap: 16, fontFamily: 'var(--font)',
                fontSize: 11, fontWeight: 700, color: 'var(--text-secondary)',
                textTransform: 'uppercase', letterSpacing: '0.5px'
              }}>
                <span style={{ cursor: 'pointer', textDecoration: 'underline' }} onClick={() => navigate('/login')}>Masuk</span>
                <span style={{ cursor: 'pointer', textDecoration: 'underline' }}>Keamanan</span>
                <span style={{ cursor: 'pointer', textDecoration: 'underline' }}>Bantuan</span>
              </div>
            </div>

            {/* Hero Content */}
            <div className="hero-layout" style={{ margin: 'auto 0', gap: 24 }}>
              <div className="hero-text-side">
                <div style={{
                  display: 'inline-flex', alignItems: 'center', gap: 6,
                  padding: '2px 10px',
                  background: 'var(--retro-yellow)',
                  border: '2px solid var(--retro-black)',
                  fontFamily: 'var(--font-pixel)',
                  fontSize: 14, color: 'var(--retro-black)',
                  textTransform: 'uppercase',
                  marginBottom: 12,
                  boxShadow: 'var(--shadow-raised-sm)',
                }}>
                  ★ MONEYTRACK REGISTRASI
                </div>
                <h1 style={{
                  fontFamily: 'var(--font-pixel)',
                  fontSize: 32, color: 'var(--retro-black)',
                  lineHeight: 1.2, marginBottom: 12,
                  textTransform: 'uppercase',
                }}>
                  Mulai Langkah Pintar<br />
                  Mengelola Keuanganmu.
                </h1>
                <p style={{
                  fontFamily: 'var(--font)',
                  color: 'var(--text-secondary)',
                  fontSize: 12, lineHeight: 1.5, marginBottom: 18,
                }}>
                  Registrasikan akunmu sekarang untuk memantau pengeluaran harian, menyusun rencana tabungan, dan membagikan laporan keuangan transparan secara mandiri.
                </p>

                <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
                  <button className="btn btn-primary btn-sm" onClick={() => navigate('/login')}>
                    Sudah Punya Akun <ArrowRight size={12} style={{ marginLeft: 4 }} />
                  </button>
                </div>
              </div>

              <div className="hero-widget-side" style={{ minWidth: 260 }}>
                <LoginHeroSvg />
              </div>
            </div>

            {/* Partners Footer */}
            <div style={{ zIndex: 2 }}>
              <div className="retro-divider" />
              <div style={{
                fontFamily: 'var(--font-pixel)', fontSize: 14,
                color: 'var(--text-muted)', textTransform: 'uppercase',
                marginBottom: 6,
              }}>
                DIDUKUNG OLEH:
              </div>
              <div style={{
                display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'center',
                fontFamily: 'var(--font)', fontSize: 10,
                color: 'var(--text-secondary)', fontWeight: 700,
                textTransform: 'uppercase', letterSpacing: '0.5px',
              }}>
                <span>Universitas Indonesia</span>
                <span>•</span>
                <span>Institut Teknologi Bandung</span>
                <span>•</span>
                <span>Universitas Gadjah Mada</span>
                <span>•</span>
                <span>BINUS University</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default Register;
