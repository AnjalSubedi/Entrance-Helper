import React from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import {
  LayoutDashboard,
  HelpCircle,
  FileSpreadsheet,
  FolderOpen,
  Users,
  CreditCard,
  Trophy,
  LogOut
} from 'lucide-react';

function Sidebar() {
  const navigate = useNavigate();

  const handleLogout = () => {
    localStorage.removeItem('isAdmin');
    navigate('/admin/login');
  };

  const navLinks = [
    { to: '/admin/dashboard', label: 'Dashboard', icon: LayoutDashboard },
    { to: '/admin/questions', label: 'Questions Hub', icon: HelpCircle },
    { to: '/admin/tests', label: 'Test Sets', icon: FileSpreadsheet },
    { to: '/admin/resources', label: 'Resources Library', icon: FolderOpen },
    { to: '/admin/users', label: 'Student Users', icon: Users },
    { to: '/admin/payments', label: 'Payment Logs', icon: CreditCard },
    { to: '/admin/leaderboard', label: 'Leaderboard', icon: Trophy },
  ];

  return (
    <aside className="w-64 bg-slate-900 border-r border-slate-800 flex flex-col h-full">
      <div className="p-6 border-b border-slate-800">
        <h1 className="text-xl font-bold text-brand-red flex items-center gap-2">
          <span className="p-1.5 bg-brand-red/10 rounded-lg text-brand-red">🎓</span>
          Entrance Nepal
        </h1>
        <p className="text-xs text-slate-500 mt-1">Gateway to Excellence Admin</p>
      </div>

      <nav className="flex-1 p-4 space-y-1.5 overflow-y-auto">
        {navLinks.map((link) => {
          const Icon = link.icon;
          return (
            <NavLink
              key={link.to}
              to={link.to}
              className={({ isActive }) =>
                `flex items-center gap-3 px-4 py-3 rounded-xl text-sm font-semibold transition-all duration-200 ${
                  isActive
                    ? 'bg-brand-red text-white shadow-lg shadow-brand-red/20'
                    : 'text-slate-400 hover:bg-slate-800/60 hover:text-slate-200'
                }`
              }
            >
              <Icon size={18} />
              {link.label}
            </NavLink>
          );
        })}
      </nav>

      <div className="p-4 border-t border-slate-800">
        <button
          onClick={handleLogout}
          className="w-full flex items-center gap-3 px-4 py-3 rounded-xl text-sm font-semibold text-slate-400 hover:bg-red-950/20 hover:text-red-400 transition-all duration-200"
        >
          <LogOut size={18} />
          Sign Out
        </button>
      </div>
    </aside>
  );
}

export default Sidebar;
