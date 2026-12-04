import { useState } from 'react';
import { Layout, Tooltip, Drawer } from 'antd';
import {
  DashboardOutlined,
  SwapOutlined,
  AppstoreOutlined,
  BarChartOutlined,
  FileTextOutlined,
  UserOutlined,
  SaveOutlined,
  MenuUnfoldOutlined,
  MenuFoldOutlined,
} from '@ant-design/icons';
import { useNavigate, useLocation, Outlet } from 'react-router-dom';
import Navbar from './Navbar';
import { useAuth } from '../../context/AuthContext';
import { MascotSvg } from '../common/Illustrations';

const { Sider, Content } = Layout;

const menuItems = [
  { key: '/',             icon: <DashboardOutlined />, label: 'Dashboard'           },
  { key: '/transactions', icon: <SwapOutlined />,      label: 'Transaksi'           },
  { key: '/savings',      icon: <SaveOutlined />,      label: 'Tabungan'            },
  { key: '/categories',   icon: <AppstoreOutlined />,  label: 'Kategori'            },
  { key: '/statistics',   icon: <BarChartOutlined />,  label: 'Statistik'           },
  { key: '/reports',      icon: <FileTextOutlined />,  label: 'Laporan'             },
  { key: '/profile',      icon: <UserOutlined />,      label: 'Profil'              },
];

const AppLayout = () => {
  const [collapsed, setCollapsed] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const navigate  = useNavigate();
  const location  = useLocation();
  const { user } = useAuth();

  const selectedKey = menuItems.find((item) => {
    if (item.key === '/') return location.pathname === '/';
    return location.pathname.startsWith(item.key);
  })?.key || '/';

  return (
    <Layout style={{ minHeight: '100vh', background: 'transparent' }} className="app-container">
      {/* ── MOBILE DRAWER ── */}
      <Drawer
        title={
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <img src="/images/logo.png" alt="Logo" style={{ width: 20, height: 20, objectFit: 'contain' }} />
            <span style={{ fontFamily: 'var(--font-pixel)', fontSize: 16 }}>MONEYTRACK</span>
          </div>
        }
        placement="left"
        onClose={() => setMobileMenuOpen(false)}
        open={mobileMenuOpen}
        width={260}
        bodyStyle={{ padding: 0, background: 'var(--retro-cream)' }}
        headerStyle={{ background: 'var(--retro-cream)', borderBottom: '3px solid var(--retro-black)' }}
        className="retro-drawer"
      >
        <div style={{
          padding: '16px',
          background: 'var(--retro-white)',
          borderBottom: '3px solid var(--retro-black)',
          textAlign: 'center',
        }}>
          <MascotSvg width={64} height={64} />
          <div style={{
            fontFamily: 'var(--font-pixel)',
            fontSize: 16,
            color: 'var(--text-primary)',
            marginTop: 6,
            textTransform: 'uppercase',
          }}>
            Halo, {user?.name || 'Pengguna'}!
          </div>
          <div style={{
            fontFamily: 'var(--font)',
            fontSize: 10,
            color: 'var(--text-muted)',
            marginTop: 2,
          }}>
            Yuk catat pengeluaranmu.
          </div>
        </div>
        <div style={{ padding: '8px 0' }}>
          {menuItems.map((item) => {
            const isActive = item.key === selectedKey;
            return (
              <div
                key={item.key}
                onClick={() => {
                  navigate(item.key);
                  setMobileMenuOpen(false);
                }}
                className={`sidebar-menu-item ${isActive ? 'sidebar-menu-item-active' : ''}`}
                style={{
                  padding: '12px 16px',
                  display: 'flex',
                  alignItems: 'center',
                }}
              >
                <span style={{ fontSize: 14, display: 'flex', alignItems: 'center' }}>
                  {item.icon}
                </span>
                <span style={{ marginLeft: 10 }}>{item.label}</span>
              </div>
            );
          })}
        </div>
      </Drawer>

      {/* ── RETRO SIDEBAR ── */}
      <Sider
        collapsible
        collapsed={collapsed}
        onCollapse={(value) => setCollapsed(value)}
        width={260}
        collapsedWidth={72}
        trigger={null}
        className="app-sidebar"
        style={{
          background:     'var(--retro-cream)',
          borderRight:    '3px solid var(--retro-black)',
          position:       'fixed',
          left:           0,
          top:            0,
          bottom:         0,
          zIndex:         100,
          height:         '100vh',
          display:        'flex',
          flexDirection:  'column',
          transition:     'all 0.2s',
        }}
      >
        {/* ── LOGO ── */}
        <div className="sidebar-logo">
          <div className="sidebar-logo-icon" style={{ padding: '2px' }}>
            <img src="/images/logo.png" alt="Logo" style={{ width: '100%', height: '100%', objectFit: 'contain' }} />
          </div>
          {!collapsed && (
            <div className="sidebar-logo-text">
              <span className="sidebar-logo-name">MoneyTrack</span>
              <div style={{
                fontFamily: 'var(--font)',
                fontSize: 9,
                color: 'var(--text-secondary)',
                fontWeight: 700,
                letterSpacing: '1px',
                marginTop: 1,
                textTransform: 'uppercase',
              }}>
                RETRO EDITION
              </div>
            </div>
          )}
        </div>

        {/* ── MASCOT (expanded only) ── */}
        {!collapsed && (
          <div style={{
            padding: '16px 16px 12px',
            textAlign: 'center',
            background: 'var(--retro-white)',
            borderBottom: '3px solid var(--retro-black)',
          }}>
            <MascotSvg width={64} height={64} />
            <div style={{
              fontFamily: 'var(--font-pixel)',
              fontSize: 16,
              color: 'var(--text-primary)',
              marginTop: 6,
              textTransform: 'uppercase',
            }}>
              Halo, {user?.name || 'Pengguna'}!
            </div>
            <div style={{
              fontFamily: 'var(--font)',
              fontSize: 10,
              color: 'var(--text-muted)',
              marginTop: 2,
            }}>
              Yuk catat pengeluaranmu.
            </div>
          </div>
        )}

        {/* ── NAVIGATION ── */}
        <div style={{ padding: '8px 0', flex: 1, overflowY: 'auto' }}>
          {menuItems.map((item) => {
            const isActive = item.key === selectedKey;
            const menuBtn = (
              <div
                key={item.key}
                onClick={() => navigate(item.key)}
                className={`sidebar-menu-item ${isActive ? 'sidebar-menu-item-active' : ''}`}
                style={{
                  padding:        collapsed ? '10px 0' : '10px 16px',
                  justifyContent: collapsed ? 'center' : 'flex-start',
                }}
              >
                <span style={{ fontSize: 14, display: 'flex', alignItems: 'center' }}>
                  {item.icon}
                </span>
                {!collapsed && <span style={{ marginLeft: 10 }}>{item.label}</span>}
              </div>
            );

            return collapsed ? (
              <Tooltip key={item.key} title={item.label} placement="right">
                {menuBtn}
              </Tooltip>
            ) : menuBtn;
          })}
        </div>

        {/* ── COLLAPSE TRIGGER ── */}
        <div
          onClick={() => setCollapsed(!collapsed)}
          style={{
            height:         44,
            display:        'flex',
            alignItems:     'center',
            justifyContent: 'center',
            borderTop:      '3px solid var(--retro-black)',
            cursor:         'pointer',
            color:          'var(--text-primary)',
            fontSize:       14,
            background:     'var(--retro-gray)',
            fontFamily:     'var(--font-pixel)',
            fontSize:       18,
            transition:     'background 0.15s',
          }}
          className="hover-glow-btn"
        >
          {collapsed ? <MenuUnfoldOutlined /> : <MenuFoldOutlined />}
          {!collapsed && <span style={{ marginLeft: 8 }}>TOGGLE</span>}
        </div>
      </Sider>

      {/* ── MAIN CONTENT ── */}
      <Layout
        className={`app-main-layout ${collapsed ? 'collapsed' : ''}`}
      >
        <Navbar onMenuClick={() => setMobileMenuOpen(true)} />
        <Content
          key={location.pathname}
          style={{ margin: '0', minHeight: 280 }}
          className="page-content"
        >
          <Outlet />
        </Content>

        {/* ── RETRO STATUS BAR ── */}
        <div className="retro-statusbar">
          <div className="retro-statusbar__section">MoneyTrack</div>
          <div className="retro-statusbar__section">
            {new Date().toLocaleDateString('id-ID', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' })}
          </div>
          <div style={{ flex: 1 }} />
          <div className="retro-statusbar__section">READY</div>
        </div>
      </Layout>
    </Layout>
  );
};

export default AppLayout;
