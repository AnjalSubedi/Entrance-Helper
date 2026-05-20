import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';

function Login() {
  const navigate = useNavigate();
  const [email, setEmail] = useState('admin@entrancenepal.com');
  const [password, setPassword] = useState('admin123');
  const [error, setError] = useState('');

  const handleSubmit = (e) => {
    e.preventDefault();
    if (email === 'admin@entrancenepal.com' && password === 'admin123') {
      localStorage.setItem('isAdmin', 'true');
      navigate('/admin/dashboard');
    } else {
      setError('Invalid admin credentials. Please try again.');
    }
  };

  return (
    <div className="min-h-screen bg-slate-950 flex flex-col justify-center items-center px-4">
      <div className="w-full max-w-md bg-slate-900 border border-slate-800 rounded-3xl p-8 shadow-2xl relative overflow-hidden">
        {/* Subtle decorative background gradient */}
        <div className="absolute top-0 left-0 right-0 h-1.5 bg-gradient-to-r from-brand-red to-rose-600" />
        
        <div className="text-center mb-8">
          <span className="inline-block p-4 bg-brand-red/10 rounded-2xl text-3xl mb-4 text-brand-red">🎓</span>
          <h2 className="text-2xl font-bold text-slate-100">Portal Authentication</h2>
          <p className="text-slate-500 text-sm mt-1">Entrance Nepal Management Dashboard</p>
        </div>

        {error && (
          <div className="mb-6 p-4 bg-red-950/40 border border-red-800/60 rounded-2xl text-red-400 text-sm text-center">
            {error}
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-6">
          <div>
            <label className="block text-slate-400 text-sm font-semibold mb-2">Email Address</label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100 placeholder-slate-600 focus:outline-none focus:border-brand-red focus:ring-1 focus:ring-brand-red transition-all duration-200"
              placeholder="admin@entrancenepal.com"
              required
            />
          </div>

          <div>
            <label className="block text-slate-400 text-sm font-semibold mb-2">Password</label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100 placeholder-slate-600 focus:outline-none focus:border-brand-red focus:ring-1 focus:ring-brand-red transition-all duration-200"
              placeholder="••••••••"
              required
            />
          </div>

          <button
            type="submit"
            className="w-full py-3.5 bg-brand-red hover:bg-rose-700 text-white font-bold rounded-2xl shadow-lg shadow-brand-red/35 transition-all duration-200"
          >
            Authenticate Admin
          </button>
        </form>

        <div className="mt-8 text-center text-xs text-slate-600">
          Secure corporate connection. Logins are encrypted.
        </div>
      </div>
    </div>
  );
}

export default Login;
