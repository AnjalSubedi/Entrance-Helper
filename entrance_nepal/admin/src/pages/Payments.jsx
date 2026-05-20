import React, { useState } from 'react';
import { Download, CreditCard, CheckCircle2, AlertTriangle, XCircle } from 'lucide-react';

const mockPayments = [
  { id: 'TXN-1012', user: 'anjal@gmail.com', bundle: 'STARTER_IOE', amount: 199, refId: 'ES-IOE92120', status: 'COMPLETED', date: '2026-05-18 14:32' },
  { id: 'TXN-1013', user: 'gaurav@gmail.com', bundle: 'BOOSTER_KU', amount: 399, refId: 'ES-KU291039', status: 'COMPLETED', date: '2026-05-18 18:15' },
  { id: 'TXN-1014', user: 'rohan@outlook.com', bundle: 'SINGLE_IOE', amount: 49, refId: '', status: 'PENDING', date: '2026-05-19 10:05' },
  { id: 'TXN-1015', user: 'guest_user@hotmail.com', bundle: 'COMBO', amount: 599, refId: 'ES-CB83912', status: 'FAILED', date: '2026-05-19 12:44' },
];

function Payments() {
  const [payments] = useState(mockPayments);
  const [statusFilter, setStatusFilter] = useState('ALL');

  const filteredPayments = payments.filter((p) => {
    if (statusFilter === 'ALL') return true;
    return p.status === statusFilter;
  });

  const exportCSV = () => {
    const headers = 'TransactionID,StudentEmail,BundleType,Amount,eSewaRefID,Status,Date\n';
    const rows = filteredPayments.map(p => 
      `${p.id},${p.user},${p.bundle},${p.amount},${p.refId},${p.status},${p.date}`
    ).join('\n');
    
    const blob = new Blob([headers + rows], { type: 'text/csv' });
    const url = window.URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.setAttribute('href', url);
    a.setAttribute('download', `payments_log_${statusFilter.toLowerCase()}.csv`);
    a.click();
  };

  const getStatusIcon = (status) => {
    switch (status) {
      case 'COMPLETED':
        return <span className="inline-flex items-center gap-1 text-emerald-400 bg-emerald-500/10 px-2.5 py-1 rounded-xl text-xs font-bold border border-emerald-500/20"><CheckCircle2 size={12} /> COMPLETED</span>;
      case 'PENDING':
        return <span className="inline-flex items-center gap-1 text-amber-400 bg-amber-500/10 px-2.5 py-1 rounded-xl text-xs font-bold border border-amber-500/20"><AlertTriangle size={12} /> PENDING</span>;
      default:
        return <span className="inline-flex items-center gap-1 text-rose-400 bg-rose-500/10 px-2.5 py-1 rounded-xl text-xs font-bold border border-rose-500/20"><XCircle size={12} /> FAILED</span>;
    }
  };

  return (
    <div className="space-y-10">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-extrabold text-slate-100">Payment Auditing</h1>
          <p className="text-slate-500 text-sm mt-1">Audit transactions logged across eSewa checkouts and promotional packages.</p>
        </div>
        <div className="flex items-center gap-3">
          <select
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
            className="bg-slate-900 border border-slate-800 rounded-2xl px-4 py-3 text-sm text-slate-300 font-bold focus:outline-none"
          >
            <option value="ALL">All Statuses</option>
            <option value="COMPLETED">COMPLETED</option>
            <option value="PENDING">PENDING</option>
            <option value="FAILED">FAILED</option>
          </select>
          
          <button
            onClick={exportCSV}
            className="flex items-center gap-2 px-5 py-3 bg-slate-900 border border-slate-800 text-slate-300 font-bold rounded-2xl hover:bg-slate-800 transition-all duration-200 text-sm"
          >
            <Download size={16} />
            Export CSV
          </button>
        </div>
      </div>

      {/* Transaction Logs Table */}
      <div className="bg-slate-900 border border-slate-800 rounded-3xl overflow-hidden shadow-lg shadow-black/20">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-xs uppercase font-bold">
                <th className="p-5">Transaction ID</th>
                <th className="p-5">User</th>
                <th className="p-5">Bundle Type</th>
                <th className="p-5">Price (NPR)</th>
                <th className="p-5">eSewa Ref</th>
                <th className="p-5">Status</th>
                <th className="p-5">Date</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-slate-300 text-sm">
              {filteredPayments.map((p) => (
                <tr key={p.id} className="hover:bg-slate-800/30 transition-colors">
                  <td className="p-5 font-bold text-slate-100 flex items-center gap-2">
                    <CreditCard size={14} className="text-slate-500" />
                    {p.id}
                  </td>
                  <td className="p-5 text-slate-300 font-medium">{p.user}</td>
                  <td className="p-5">
                    <span className="font-semibold text-slate-400">{p.bundle}</span>
                  </td>
                  <td className="p-5 font-bold text-brand-red">NPR {p.amount}</td>
                  <td className="p-5 text-slate-400 font-mono text-xs">{p.refId || 'N/A'}</td>
                  <td className="p-5">{getStatusIcon(p.status)}</td>
                  <td className="p-5 text-slate-500 font-medium">{p.date}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export default Payments;
