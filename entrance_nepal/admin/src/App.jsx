import React from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import Login from './pages/Login.jsx';
import Dashboard from './pages/Dashboard.jsx';
import Questions from './pages/Questions.jsx';
import Tests from './pages/Tests.jsx';
import Resources from './pages/Resources.jsx';
import Users from './pages/Users.jsx';
import Payments from './pages/Payments.jsx';
import Leaderboard from './pages/Leaderboard.jsx';
import Sidebar from './components/Sidebar.jsx';

function PrivateLayout({ children }) {
  const isAdmin = localStorage.getItem('isAdmin') === 'true';

  if (!isAdmin) {
    return <Navigate to="/admin/login" replace />;
  }

  return (
    <div className="flex h-screen overflow-hidden bg-slate-950 text-slate-100">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-8 lg:p-12">
        {children}
      </main>
    </div>
  );
}

function App() {
  return (
    <Router>
      <Routes>
        <Route path="/admin/login" element={<Login />} />
        
        <Route path="/admin/dashboard" element={
          <PrivateLayout>
            <Dashboard />
          </PrivateLayout>
        } />
        
        <Route path="/admin/questions" element={
          <PrivateLayout>
            <Questions />
          </PrivateLayout>
        } />

        <Route path="/admin/tests" element={
          <PrivateLayout>
            <Tests />
          </PrivateLayout>
        } />

        <Route path="/admin/resources" element={
          <PrivateLayout>
            <Resources />
          </PrivateLayout>
        } />

        <Route path="/admin/users" element={
          <PrivateLayout>
            <Users />
          </PrivateLayout>
        } />

        <Route path="/admin/payments" element={
          <PrivateLayout>
            <Payments />
          </PrivateLayout>
        } />

        <Route path="/admin/leaderboard" element={
          <PrivateLayout>
            <Leaderboard />
          </PrivateLayout>
        } />

        <Route path="*" element={<Navigate to="/admin/login" replace />} />
      </Routes>
    </Router>
  );
}

export default App;
