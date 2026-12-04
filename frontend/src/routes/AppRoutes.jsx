import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import AppLayout from '../components/layout/AppLayout';
import Login from '../pages/Login';
import Register from '../pages/Register';
import Dashboard from '../pages/Dashboard';
import Transactions from '../pages/Transactions';
import SavingGoals from '../pages/SavingGoals';
import SavingGoalsHistory from '../pages/SavingGoalsHistory';
import Categories from '../pages/Categories';
import Statistics from '../pages/Statistics';
import Reports from '../pages/Reports';
import Profile from '../pages/Profile';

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
      </Routes>
    </BrowserRouter>
  );
};

export default AppRoutes;
