import { useEffect, useState, useCallback } from 'react';
import { Form, Input, InputNumber, Button, message, Row, Col } from 'antd';
import { User, Lock, Settings, Save } from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import settingsService from '../services/settingsService';

const SectionCard = ({ icon: Icon, title, color, children }) => (
  <div className="card anim-fade-up" style={{ height: '100%' }}>
    <div className="card-header">
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        <div style={{
          width: 32, height: 32,
          border: '2px solid var(--retro-black)',
          background: `color-mix(in srgb, ${color} 22%, white)`,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          flexShrink: 0,
        }}>
          <Icon size={14} color="var(--retro-black)" />
        </div>
        <span className="card-title">{title}</span>
      </div>
    </div>
    <div>{children}</div>
  </div>
);

const Profile = () => {
  const { user, updateUser } = useAuth();
  const [settings, setSettings]           = useState(null);
  const [loading, setLoading]             = useState(true);
  
  // Form hooks
  const [profileForm]                     = Form.useForm();
  const [settingsForm]                    = Form.useForm();
  const [passwordForm]                    = Form.useForm();
  
  // Loading states
  const [profileLoading, setProfileLoading]   = useState(false);
  const [settingsLoading, setSettingsLoading] = useState(false);
  const [passwordLoading, setPasswordLoading] = useState(false);

  // Edit / Toggle states
  const [isEditingProfile, setIsEditingProfile]   = useState(false);
  const [isEditingSettings, setIsEditingSettings] = useState(false);

  // Avatar upload states
  const [avatarFile, setAvatarFile]       = useState(null);
  const [avatarPreview, setAvatarPreview] = useState(null);

  const fetchSettings = useCallback(async () => {
    try { 
      const data = await settingsService.get(); 
      setSettings(data); 
      settingsForm.setFieldsValue(data); 
    }
    catch (err) { 
      console.error(err); 
    }
    finally { 
      setLoading(false); 
    }
  }, [settingsForm]);

  useEffect(() => {
    const load = async () => { await fetchSettings(); };
    load();
  }, [fetchSettings]);

  useEffect(() => {
    if (user) {
      profileForm.setFieldsValue({ name: user.name, email: user.email });
    }
  }, [user, profileForm]);

  useEffect(() => {
    return () => {
      if (avatarPreview) {
        URL.revokeObjectURL(avatarPreview);
      }
    };
  }, [avatarPreview]);

  const handleAvatarChange = (e) => {
    const file = e.target.files[0];
    if (file) {
      const allowedTypes = ['image/jpeg', 'image/png', 'image/gif'];
      if (!allowedTypes.includes(file.type)) {
        message.error('Format foto harus JPG, PNG, atau GIF');
        return;
      }
      // Validate file size (max 2MB)
      if (file.size > 2 * 1024 * 1024) {
        message.error('Ukuran file maksimal 2MB');
        return;
      }
      setAvatarFile(file);
      setAvatarPreview((prev) => {
        if (prev) URL.revokeObjectURL(prev);
        return URL.createObjectURL(file);
      });
    }
  };

  const handleUpdateProfile = async (values) => {
    setProfileLoading(true);
    try {
      let requestData;
      if (avatarFile) {
        requestData = new FormData();
        requestData.append('name', values.name);
        requestData.append('email', values.email);
        requestData.append('avatar', avatarFile);
      } else {
        requestData = values;
      }

      const updatedUser = await settingsService.updateProfile(requestData);
      updateUser(updatedUser);
      message.success('Profil diperbarui');
      setIsEditingProfile(false);
      setAvatarFile(null);
      setAvatarPreview(null);
    }
    catch (err) { 
      if (err.response?.data?.errors) {
        const errorDetails = Object.values(err.response.data.errors).flat().join(', ');
        message.error(`Gagal: ${errorDetails}`);
      } else {
        message.error(err.response?.data?.message || 'Gagal memperbarui profil'); 
      }
    }
    finally { 
      setProfileLoading(false); 
    }
  };

  const handleUpdateSettings = async (values) => {
    setSettingsLoading(true);
    try { 
      const data = await settingsService.update(values); 
      setSettings(data);
      message.success('Pengaturan diperbarui'); 
      setIsEditingSettings(false);
    }
    catch { 
      message.error('Gagal memperbarui pengaturan'); 
    }
    finally { 
      setSettingsLoading(false); 
    }
  };

  const handleChangePassword = async (values) => {
    setPasswordLoading(true);
    try { 
      await settingsService.changePassword(values); 
      message.success('Password berhasil diubah'); 
      passwordForm.resetFields(); 
    }
    catch (err) { 
      message.error(err.response?.data?.errors?.current_password?.[0] || 'Gagal mengubah password'); 
    }
    finally { 
      setPasswordLoading(false); 
    }
  };

  if (loading) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', minHeight: '60vh', gap: 16 }}>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 24 }}>LOADING PROFILE...</div>
        <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 20, color: 'var(--retro-blue)', animation: 'blink 1s step-end infinite' }}>▌</div>
      </div>
    );
  }

  const initials = user?.name ? user.name.split(' ').slice(0, 2).map(w => w[0]).join('').toUpperCase() : 'MT';

  return (
    <div>
      <div className="page-header">
        <div>
          <div className="page-title">Profil</div>
          <div className="page-subtitle">Kelola informasi akun dan pengaturan</div>
        </div>
      </div>

      {/* Profile Hero — Retro Window */}
      <div className="card anim-fade-up" style={{ marginBottom: 20, padding: 0, overflow: 'hidden' }}>
        <div style={{
          background: 'var(--retro-yellow)',
          padding: '20px 24px',
          borderBottom: '3px solid var(--retro-black)',
          display: 'flex', alignItems: 'center', gap: 16,
        }}>
          <div style={{
            width: 60, height: 60,
            border: '3px solid var(--retro-black)',
            background: 'var(--retro-white)',
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            fontFamily: 'var(--font-pixel)', fontSize: 28,
            color: 'var(--retro-black)', flexShrink: 0,
            boxShadow: 'var(--shadow-raised-sm)',
            overflow: 'hidden',
          }}>
            {user?.avatar_url ? (
              <img src={user.avatar_url} alt="avatar" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
            ) : (
              initials
            )}
          </div>
          <div>
            <div style={{ fontFamily: 'var(--font-pixel)', fontSize: 24, color: 'var(--retro-black)', textTransform: 'uppercase' }}>{user?.name}</div>
            <div style={{ fontSize: 12, color: 'var(--text-secondary)', fontFamily: 'var(--font)' }}>{user?.email}</div>
          </div>
        </div>
        <div style={{ padding: '8px 24px', display: 'flex', gap: 14, flexWrap: 'wrap', background: 'var(--retro-gray-light)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <div style={{ width: 8, height: 8, background: 'var(--retro-green)', border: '1px solid var(--retro-black)' }} />
            <span style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)' }}>Akun Aktif</span>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <span style={{ fontSize: 11, color: 'var(--text-muted)', fontFamily: 'var(--font)' }}>Role: Pengguna</span>
          </div>
        </div>
      </div>

      <Row gutter={[16, 16]}>
        {/* Profile Card */}
        <Col xs={24} lg={12} className="anim-fade-up anim-d1">
          <SectionCard icon={User} title="PROFIL SAYA" color="var(--retro-blue)">
            {!isEditingProfile ? (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 16 }}>
                  <div style={{
                    width: 72, height: 72,
                    border: '3px solid var(--retro-black)',
                    background: 'var(--retro-white)',
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                    fontFamily: 'var(--font-pixel)', fontSize: 32,
                    color: 'var(--retro-black)', flexShrink: 0,
                    boxShadow: 'var(--shadow-raised-sm)',
                    overflow: 'hidden',
                  }}>
                    {user?.avatar_url ? (
                      <img src={user.avatar_url} alt="avatar" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                    ) : (
                      initials
                    )}
                  </div>
                  <div>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: 0.5 }}>Nama Pengguna</div>
                    <div style={{ fontSize: 16, fontWeight: 'bold', color: 'var(--retro-black)' }}>{user?.name}</div>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: 0.5, marginTop: 8 }}>Alamat Email</div>
                    <div style={{ fontSize: 14, color: 'var(--text-secondary)' }}>{user?.email}</div>
                  </div>
                </div>
                <div style={{ marginTop: 8 }}>
                  <Button 
                    type="primary" 
                    onClick={() => {
                      profileForm.setFieldsValue({ name: user.name, email: user.email });
                      setIsEditingProfile(true);
                    }}
                    icon={<User size={14} />}
                  >
                    EDIT PROFIL
                  </Button>
                </div>
              </div>
            ) : (
              <Form form={profileForm} layout="vertical" onFinish={handleUpdateProfile}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 16, marginBottom: 20 }}>
                  <div style={{
                    width: 72, height: 72,
                    border: '3px solid var(--retro-black)',
                    background: 'var(--retro-white)',
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                    fontFamily: 'var(--font-pixel)', fontSize: 32,
                    color: 'var(--retro-black)', flexShrink: 0,
                    boxShadow: 'var(--shadow-raised-sm)',
                    overflow: 'hidden',
                  }}>
                    {avatarPreview ? (
                      <img src={avatarPreview} alt="preview" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                    ) : user?.avatar_url ? (
                      <img src={user.avatar_url} alt="avatar" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                    ) : (
                      initials
                    )}
                  </div>
                  <div>
                    <input 
                      type="file" 
                      id="avatar-upload" 
                      accept="image/jpeg,image/png,image/gif" 
                      style={{ display: 'none' }} 
                      onChange={handleAvatarChange} 
                    />
                    <button 
                      type="button" 
                      className="btn btn-primary btn-sm"
                      onClick={() => document.getElementById('avatar-upload').click()}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        cursor: 'pointer',
                        userSelect: 'none',
                        margin: 0,
                      }}
                    >
                      PILIH FOTO
                    </button>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 6 }}>Format: JPG, PNG, GIF (Maks. 2MB)</div>
                  </div>
                </div>

                <Form.Item name="name" label="NAMA" rules={[{ required: true, message: 'Wajib' }]}>
                  <Input placeholder="Nama lengkap" style={{ height: 38 }} />
                </Form.Item>
                <Form.Item name="email" label="EMAIL" rules={[{ required: true, type: 'email' }]}>
                  <Input placeholder="email@domain.com" style={{ height: 38 }} />
                </Form.Item>
                <div style={{ display: 'flex', gap: 10 }}>
                  <Button type="primary" htmlType="submit" loading={profileLoading} icon={<Save size={14} />}>SIMPAN</Button>
                  <Button 
                    type="default" 
                    onClick={() => {
                      setIsEditingProfile(false);
                      setAvatarFile(null);
                      setAvatarPreview(null);
                    }}
                    style={{ border: '2px solid var(--retro-black)', background: 'var(--retro-gray-light)' }}
                  >
                    BATAL
                  </Button>
                </div>
              </Form>
            )}
          </SectionCard>
        </Col>

        {/* Password Card */}
        <Col xs={24} lg={12} className="anim-fade-up anim-d2">
          <SectionCard icon={Lock} title="UBAH PASSWORD" color="var(--retro-red)">
            <Form form={passwordForm} layout="vertical" onFinish={handleChangePassword}>
              <Form.Item name="current_password" label="PASSWORD LAMA" rules={[{ required: true, message: 'Wajib' }]}>
                <Input.Password placeholder="••••••••" style={{ height: 38 }} />
              </Form.Item>
              <Form.Item name="password" label="PASSWORD BARU" rules={[{ required: true, min: 6, message: 'Min 6 karakter' }]}>
                <Input.Password placeholder="••••••••" style={{ height: 38 }} />
              </Form.Item>
              <Form.Item name="password_confirmation" label="KONFIRMASI" dependencies={['password']}
                rules={[{ required: true, message: 'Wajib' }, ({ getFieldValue }) => ({ validator(_, value) { if (!value || getFieldValue('password') === value) return Promise.resolve(); return Promise.reject(new Error('Tidak cocok')); } })]}>
                <Input.Password placeholder="••••••••" style={{ height: 38 }} />
              </Form.Item>
              <Button type="primary" htmlType="submit" loading={passwordLoading} icon={<Lock size={14} />}
                style={{ background: 'var(--retro-red)', borderColor: 'var(--retro-red)', color: 'white' }}>
                UBAH
              </Button>
            </Form>
          </SectionCard>
        </Col>

        {/* Settings Card */}
        <Col xs={24} className="anim-fade-up anim-d3">
          <SectionCard icon={Settings} title="PENGATURAN & BUDGET" color="var(--retro-orange)">
            {!isEditingSettings ? (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
                <Row gutter={[16, 16]}>
                  <Col xs={24} sm={8}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: 0.5 }}>Nama Orang Tua</div>
                    <div style={{ fontSize: 15, fontWeight: 'bold', color: 'var(--retro-black)' }}>{settings?.parent_name || '-'}</div>
                  </Col>
                  <Col xs={24} sm={8}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: 0.5 }}>Telepon Orang Tua</div>
                    <div style={{ fontSize: 15, fontWeight: 'bold', color: 'var(--retro-black)' }}>{settings?.parent_phone || '-'}</div>
                  </Col>
                  <Col xs={24} sm={8}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: 0.5 }}>Email Orang Tua</div>
                    <div style={{ fontSize: 15, fontWeight: 'bold', color: 'var(--retro-black)' }}>{settings?.parent_email || '-'}</div>
                  </Col>
                  <Col xs={24}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: 0.5 }}>Budget Bulanan</div>
                    <div style={{ fontSize: 20, fontFamily: 'var(--font-pixel)', color: 'var(--retro-orange)' }}>
                      Rp {settings?.monthly_budget ? Number(settings.monthly_budget).toLocaleString('id-ID') : '0'}
                    </div>
                  </Col>
                </Row>
                <div style={{ marginTop: 8 }}>
                  <Button 
                    type="primary" 
                    onClick={() => {
                      settingsForm.setFieldsValue(settings);
                      setIsEditingSettings(true);
                    }}
                    style={{ background: 'var(--retro-orange)', borderColor: 'var(--retro-orange)', color: 'white' }}
                    icon={<Settings size={14} />}
                  >
                    EDIT BUDGET & ORTU
                  </Button>
                </div>
              </div>
            ) : (
              <Form form={settingsForm} layout="vertical" onFinish={handleUpdateSettings}>
                <Row gutter={[12, 0]}>
                  <Col xs={24} sm={8}>
                    <Form.Item name="parent_name" label="NAMA ORTU"><Input placeholder="Nama orang tua" style={{ height: 38 }} /></Form.Item>
                  </Col>
                  <Col xs={24} sm={8}>
                    <Form.Item name="parent_phone" label="TELEPON"><Input placeholder="08xxxxxxxxxx" style={{ height: 38 }} /></Form.Item>
                  </Col>
                  <Col xs={24} sm={8}>
                    <Form.Item name="parent_email" label="EMAIL ORTU" rules={[{ type: 'email', message: 'Format email tidak valid' }]}><Input placeholder="email@example.com" style={{ height: 38 }} /></Form.Item>
                  </Col>
                  <Col xs={24}>
                    <Form.Item name="monthly_budget" label="BUDGET BULANAN (RP)">
                      <InputNumber style={{ width: '100%', maxWidth: 320, height: 38 }} min={0}
                        formatter={(value) => `${value}`.replace(/\B(?=(\d{3})+(?!\d))/g, '.')}
                        parser={(value) => (value ? `${value}`.replace(/\./g, '') : '')} placeholder="Masukkan budget" />
                    </Form.Item>
                  </Col>
                </Row>
                <div style={{ display: 'flex', gap: 10 }}>
                  <Button type="primary" htmlType="submit" loading={settingsLoading} icon={<Save size={14} />}>SIMPAN</Button>
                  <Button 
                    type="default" 
                    onClick={() => setIsEditingSettings(false)}
                    style={{ border: '2px solid var(--retro-black)', background: 'var(--retro-gray-light)' }}
                  >
                    BATAL
                  </Button>
                </div>
              </Form>
            )}
          </SectionCard>
        </Col>
      </Row>
    </div>
  );
};

export default Profile;
