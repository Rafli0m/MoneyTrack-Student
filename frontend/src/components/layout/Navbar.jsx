import { useState, useEffect } from 'react';
import { Layout, Dropdown, Typography, Space, Button } from 'antd';
import {
  LogoutOutlined,
  SettingOutlined,
  BellOutlined,
  MenuOutlined,
} from '@ant-design/icons';
import { useAuth } from '../../context/AuthContext';
import { useNavigate } from 'react-router-dom';

const { Header } = Layout;
const { Text } = Typography;

const getGreeting = () => {
  const h = new Date().getHours();
  if (h < 11) return 'SELAMAT PAGI';
  if (h < 15) return 'SELAMAT SIANG';
  if (h < 19) return 'SELAMAT SORE';
  return 'SELAMAT MALAM';
};

const Navbar = ({ onMenuClick }) => {
  const { user, logout } = useAuth();
  const navigate = useNavigate();

  const handleLogout = async () => {
    await logout();
    navigate('/login');
  };

  const menuItems = [
    {
      key:     'profile',
      icon:    <SettingOutlined />,
      label:   'Pengaturan Profil',
      onClick: () => navigate('/profile'),
    },
    { type: 'divider' },
    {
      key:     'logout',
      icon:    <LogoutOutlined />,
      label:   'Keluar',
      onClick: handleLogout,
      danger:  true,
    },
  ];

  return (
    <Header
      className="app-navbar"
      style={{
        background:       'var(--retro-cream)',
        padding:          '0 24px',
        display:          'flex',
        alignItems:       'center',
        justifyContent:   'space-between',
        height:           'var(--navbar-height)',
        position:         'sticky',
        top:              0,
        zIndex:           99,
        borderBottom:     '3px solid var(--retro-black)',
      }}
    >
      {/* Left: Greeting — Terminal style */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
        <button
          className="icon-btn mobile-menu-trigger"
          style={{ width: 34, height: 34 }}
          onClick={onMenuClick}
        >
          <MenuOutlined style={{ fontSize: 16 }} />
        </button>
        <span style={{
          fontFamily: 'var(--font-pixel)',
          fontSize: 14,
          color: 'var(--retro-green)',
          background: 'var(--retro-black)',
          padding: '2px 8px',
          border: '2px solid var(--retro-black)',
        }}>
          C:\&gt;
        </span>
        <Text className="navbar-greeting" style={{
          fontFamily: 'var(--font-pixel)',
          fontSize: 20,
          color: 'var(--text-primary)',
        }}>
          {getGreeting()}, {user?.name || 'PENGGUNA'}
        </Text>
        <span className="navbar-greeting-cursor" style={{
          fontFamily: 'var(--font-pixel)',
          fontSize: 20,
          animation: 'blink 1s step-end infinite',
          color: 'var(--text-primary)',
        }}>▌</span>
        <Text className="navbar-mobile-brand" style={{
          fontFamily: 'var(--font-pixel)',
          fontSize: 20,
          color: 'var(--text-primary)',
          display: 'none',
        }}>
          MONEYTRACK
        </Text>
      </div>

      {/* Right: Actions */}
      <Space size={8}>
        {/* Notification Button */}
        <button
          className="icon-btn"
          style={{ width: 34, height: 34 }}
          onClick={() => {}}
        >
          <BellOutlined style={{ fontSize: 14 }} />
        </button>

        {/* Profile Dropdown */}
        <Dropdown menu={{ items: menuItems }} placement="bottomRight" trigger={['click']}>
          <div
            style={{
              display:      'flex',
              alignItems:   'center',
              gap:          8,
              padding:      '4px 10px',
              cursor:       'pointer',
              border:       '2px solid var(--retro-black)',
              background:   'var(--retro-yellow)',
              boxShadow:    'var(--shadow-raised-sm)',
              transition:   'all 0.1s',
            }}
          >
            <div className="navbar-avatar" style={{ overflow: 'hidden', padding: 0 }}>
              {user?.avatar_url ? (
                <img src={user.avatar_url} alt="avatar" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
              ) : (
                user?.name ? user.name[0].toUpperCase() : '?'
              )}
            </div>
            <span style={{
              fontFamily: 'var(--font-pixel)',
              fontSize: 18,
              color: 'var(--retro-black)',
            }}>
              {user?.name ? user.name.split(' ')[0].toUpperCase() : 'USER'}
            </span>
          </div>
        </Dropdown>
      </Space>
    </Header>
  );
};

export default Navbar;
