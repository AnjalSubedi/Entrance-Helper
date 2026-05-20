import React from 'react';
import {
  LineChart,
  Line,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
  Legend
} from 'recharts';
import { Users, BookOpen, DollarSign, Activity } from 'lucide-react';

const revenueData = [
  { date: 'May 10', revenue: 2450 },
  { date: 'May 11', revenue: 3890 },
  { date: 'May 12', revenue: 4120 },
  { date: 'May 13', revenue: 5600 },
  { date: 'May 14', revenue: 4890 },
  { date: 'May 15', revenue: 7100 },
  { date: 'May 16', revenue: 8400 },
  { date: 'May 17', revenue: 9900 },
  { date: 'May 18', revenue: 11200 },
  { date: 'May 19', revenue: 14500 },
];

const testData = [
  { date: 'May 12', IOE: 145, KU: 98 },
  { date: 'May 13', IOE: 198, KU: 112 },
  { date: 'May 14', IOE: 210, KU: 132 },
  { date: 'May 15', IOE: 289, KU: 145 },
  { date: 'May 16', IOE: 320, KU: 180 },
  { date: 'May 17', IOE: 398, KU: 210 },
  { date: 'May 18', IOE: 420, KU: 245 },
];

function Dashboard() {
  const stats = [
    { label: 'Total Enrolled Users', value: '4,892 Students', icon: Users, change: '+12% this week', color: 'text-blue-500 bg-blue-500/10 border-blue-500/20' },
    { label: 'Tests Attempted Today', value: '1,450 Sessions', icon: BookOpen, change: '+32% vs yesterday', color: 'text-emerald-500 bg-emerald-500/10 border-emerald-500/20' },
    { label: 'Revenue This Month', value: 'Rs 145,800', icon: DollarSign, change: '+22% month-on-month', color: 'text-rose-500 bg-rose-500/10 border-rose-500/20' },
    { label: 'Active Live Sessions', value: '142 Active', icon: Activity, change: 'Real-time monitoring', color: 'text-amber-500 bg-amber-500/10 border-amber-500/20' },
  ];

  return (
    <div className="space-y-10">
      <div>
        <h1 className="text-3xl font-extrabold text-slate-100">Portal Dashboard</h1>
        <p className="text-slate-500 text-sm mt-1">Real-time indicators across prep execution, transactions, and user graphs.</p>
      </div>

      {/* KPI Cards Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4 gap-6">
        {stats.map((stat, i) => {
          const Icon = stat.icon;
          return (
            <div key={i} className="bg-slate-900 border border-slate-800 rounded-3xl p-6 relative overflow-hidden flex flex-col justify-between h-44 shadow-lg shadow-black/30">
              <div className="flex justify-between items-start">
                <span className="text-slate-400 text-sm font-semibold">{stat.label}</span>
                <span className={`p-3 rounded-2xl border ${stat.color}`}>
                  <Icon size={20} />
                </span>
              </div>
              <div>
                <h3 className="text-2xl font-bold text-slate-100">{stat.value}</h3>
                <span className="text-xs text-slate-500 block mt-2 font-medium">{stat.change}</span>
              </div>
            </div>
          );
        })}
      </div>

      {/* Recharts Graphs Section */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        {/* Line Chart - Daily Revenue */}
        <div className="bg-slate-900 border border-slate-800 rounded-3xl p-6 shadow-lg shadow-black/20">
          <div className="mb-6">
            <h3 className="text-lg font-bold text-slate-100">Daily Revenue Performance</h3>
            <p className="text-xs text-slate-500">Gross prep packs checkout sums in NPR</p>
          </div>
          <div className="h-80 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={revenueData}>
                <CartesianGrid strokeDasharray="3 3" stroke="#1e293b" />
                <XAxis dataKey="date" stroke="#64748b" fontSize={11} tickLine={false} />
                <YAxis stroke="#64748b" fontSize={11} tickLine={false} />
                <Tooltip contentStyle={{ backgroundColor: '#0f172a', borderColor: '#1e293b', borderRadius: '16px' }} />
                <Line type="monotone" dataKey="revenue" stroke="#C0392B" strokeWidth={3} dot={{ r: 4 }} activeDot={{ r: 8 }} />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Bar Chart - IOE vs KU Tests */}
        <div className="bg-slate-900 border border-slate-800 rounded-3xl p-6 shadow-lg shadow-black/20">
          <div className="mb-6">
            <h3 className="text-lg font-bold text-slate-100">Mock Tests Conducted</h3>
            <p className="text-xs text-slate-500">Daily comparative practice sessions metrics (IOE vs KU)</p>
          </div>
          <div className="h-80 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={testData}>
                <CartesianGrid strokeDasharray="3 3" stroke="#1e293b" />
                <XAxis dataKey="date" stroke="#64748b" fontSize={11} tickLine={false} />
                <YAxis stroke="#64748b" fontSize={11} tickLine={false} />
                <Tooltip contentStyle={{ backgroundColor: '#0f172a', borderColor: '#1e293b', borderRadius: '16px' }} />
                <Legend iconType="circle" />
                <Bar dataKey="IOE" fill="#C0392B" radius={[4, 4, 0, 0]} />
                <Bar dataKey="KU" fill="#1e293b" stroke="#64748b" strokeWidth={1} radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>
    </div>
  );
}

export default Dashboard;
