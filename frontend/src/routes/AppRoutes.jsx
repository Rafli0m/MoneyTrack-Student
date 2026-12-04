import { lazy, Suspense } from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import AppLayout from '../components/layout/AppLayout';

const Login = lazy(() => import('../pages/Login'));
const Register = lazy(() => import('../pages/Register'));
const Dashboard = lazy(() => import('../pages/Dashboard'));
const Transactions = lazy(() => import('../pages/Transactions'));
const SavingGoals = lazy(() => import('../pages/SavingGoals'));
const SavingGoalsHistory = lazy(() => import('../pages/SavingGoalsHistory'));
const Categories = lazy(() => import('../pages/Categories'));
const Statistics = lazy(() => import('../pages/Statistics'));
const Reports = lazy(() => import('../pages/Reports'));
const Profile = lazy(() => import('../pages/Profile'));
const NotFound = lazy(() => import('../pages/NotFound'));

const LoadingScreen = () => (
  <div style={{
    display: 'flex', flexDirection: 'column',
    justifyContent: 'center', alignItems: 'center',
    height: '100vh', gap: 16,
    background: '#1a1a2e',
    fontFamily: "'VT323', monospace",
  }}>
    <div style={{
      border: '3px solid #FFD93D',
      padding: '32px 48px',
      textAlign: 'center',
    }}>
      <div style={{
        fontSize: 36,
        color: '#27AE60',
        marginBottom: 16,
        letterSpacing: '2px',
      }}>
        MONEYTRACK
      </div>
      <div style={{
        fontSize: 20,
        color: '#FFD93D',
        marginBottom: 12,
      }}>
        ████████████░░░░ 75%
      </div>
      <div style={{
        fontSize: 18,
        color: '#27AE60',
        animation: 'blink 1s step-end infinite',
      }}>
        LOADING SYSTEM...▌
      </div>
    </div>
    <div style={{
      fontSize: 14,
      color: '#808080',
      fontFamily: "'Space Mono', monospace",
      marginTop: 8,
    }}>
      © 2026 MoneyTrack Retro Edition
    </div>
  </div>
);

const ProtectedRoute = ({ children }) => {
  const { isAuthenticated, loading } = useAuth();

  if (loading) return <LoadingScreen />;

  if (!isAuthenticated) {
    return <Navigate to="/login" replace />;
  }

  return children;
};

const PublicRoute = ({ children }) => {
  const { isAuthenticated, loading } = useAuth();

  if (loading) return <LoadingScreen />;

  if (isAuthenticated) {
    return <Navigate to="/" replace />;
  }

  return children;
};

const AppRoutes = () => {
  return (
    <BrowserRouter>
      <Suspense fallback={<LoadingScreen />}>
        <Routes>
          <Route
            path="/login"
            element={
              <PublicRoute>
                <Login />
              </PublicRoute>
            }
          />
          <Route
            path="/register"
            element={
              <PublicRoute>
                <Register />
              </PublicRoute>
            }
          />
          <Route
            path="/"
            element={
              <ProtectedRoute>
                <AppLayout />
              </ProtectedRoute>
            }
          >
            <Route index element={<Dashboard />} />
            <Route path="transactions" element={<Transactions />} />
            <Route path="savings" element={<SavingGoals />} />
            <Route path="savings-history" element={<SavingGoalsHistory />} />
            <Route path="categories" element={<Categories />} />
            <Route path="statistics" element={<Statistics />} />
            <Route path="reports" element={<Reports />} />
            <Route path="profile" element={<Profile />} />
          </Route>
          <Route path="*" element={<NotFound />} />
        </Routes>
      </Suspense>
    </BrowserRouter>
  );
};

export default AppRoutes;
