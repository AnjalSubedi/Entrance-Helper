import React, { useState } from 'react';
import { Search, Eye, Edit2, ShieldAlert } from 'lucide-react';

const mockUsers = [
  { id: '1', name: 'Anjal Subedi', email: 'anjal@gmail.com', targetExam: 'IOE', ioeCredits: 4, kuCredits: 1, comboCredits: 0, joinedDate: '2026-05-01' },
  { id: '2', name: 'Gaurav Poudel', email: 'gaurav@gmail.com', targetExam: 'KU', ioeCredits: 0, kuCredits: 12, comboCredits: 2, joinedDate: '2026-05-03' },
  { id: '3', name: 'Rohan Shrestha', email: 'rohan@outlook.com', targetExam: 'IOE', ioeCredits: 2, kuCredits: 0, comboCredits: 0, joinedDate: '2026-05-15' },
];

function Users() {
  const [users, setUsers] = useState(mockUsers);
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedUser, setSelectedUser] = useState(null);
  const [showAdjustModal, setShowAdjustModal] = useState(false);

  // Credit Override State
  const [creditAdjustment, setCreditAdjustment] = useState({
    examType: 'IOE',
    credits: '5',
    reason: 'Promotional Grant',
  });

  const handleSearchChange = (e) => {
    setSearchTerm(e.target.value);
  };

  const handleAdjustSubmit = (e) => {
    e.preventDefault();
    const count = parseInt(creditAdjustment.credits);

    setUsers(
      users.map((u) => {
        if (u.id === selectedUser.id) {
          return {
            ...u,
            ioeCredits: creditAdjustment.examType === 'IOE' ? u.ioeCredits + count : u.ioeCredits,
            kuCredits: creditAdjustment.examType === 'KU' ? u.kuCredits + count : u.kuCredits,
            comboCredits: creditAdjustment.examType === 'COMBO' ? u.comboCredits + count : u.comboCredits,
          };
        }
        return u;
      })
    );

    alert(`Successfully granted ${count} ${creditAdjustment.examType} credits to student: ${selectedUser.name}!`);
    setShowAdjustModal(false);
    setSelectedUser(null);
  };

  const filteredUsers = users.filter((u) =>
    u.email.toLowerCase().includes(searchTerm.toLowerCase()) ||
    u.name.toLowerCase().includes(searchTerm.toLowerCase())
  );

  return (
    <div className="space-y-10">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-extrabold text-slate-100">Student Profiles</h1>
          <p className="text-slate-500 text-sm mt-1">Audit enrolled student credentials, test histories, and balance adjustments.</p>
        </div>
        <div className="relative max-w-sm w-full">
          <input
            type="text"
            value={searchTerm}
            onChange={handleSearchChange}
            placeholder="Search by student email..."
            className="w-full bg-slate-900 border border-slate-800 rounded-2xl pl-11 pr-4 py-3 text-sm text-slate-100 placeholder-slate-500 focus:outline-none"
          />
          <Search className="absolute left-4 top-3.5 text-slate-500" size={18} />
        </div>
      </div>

      {/* Adjust Credit Modal */}
      {showAdjustModal && selectedUser && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-slate-900 border border-slate-800 rounded-3xl p-8 max-w-lg w-full relative">
            <h2 className="text-xl font-bold mb-2">Adjust Credit Balances</h2>
            <p className="text-slate-400 text-xs mb-6">User: {selectedUser.name} ({selectedUser.email})</p>
            
            <form onSubmit={handleAdjustSubmit} className="space-y-5">
              <div>
                <label className="block text-slate-400 text-sm font-semibold mb-2">Target Credit Bucket</label>
                <select
                  value={creditAdjustment.examType}
                  onChange={(e) => setCreditAdjustment({ ...creditAdjustment, examType: e.target.value })}
                  className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100"
                >
                  <option value="IOE">IOE Credits</option>
                  <option value="KU">KU Credits</option>
                  <option value="COMBO">Combo (IOE + KU) Credits</option>
                </select>
              </div>

              <div>
                <label className="block text-slate-400 text-sm font-semibold mb-2">Adjustment Amount</label>
                <input
                  type="number"
                  value={creditAdjustment.credits}
                  onChange={(e) => setCreditAdjustment({ ...creditAdjustment, credits: e.target.value })}
                  className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100"
                  required
                />
              </div>

              <div>
                <label className="block text-slate-400 text-sm font-semibold mb-2">Adjustment Reason</label>
                <textarea
                  value={creditAdjustment.reason}
                  onChange={(e) => setCreditAdjustment({ ...creditAdjustment, reason: e.target.value })}
                  className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100 h-20"
                  placeholder="e.g. Compensate payment delay"
                  required
                />
              </div>

              <div className="flex gap-4 mt-6">
                <button
                  type="button"
                  onClick={() => {
                    setShowAdjustModal(false);
                    setSelectedUser(null);
                  }}
                  className="flex-1 py-3 bg-slate-850 rounded-2xl text-slate-400 font-bold hover:bg-slate-800"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="flex-1 py-3 bg-brand-red text-white font-bold rounded-2xl hover:bg-rose-700 shadow-lg"
                >
                  Adjust Credits
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Users Database Table */}
      <div className="bg-slate-900 border border-slate-800 rounded-3xl overflow-hidden shadow-lg shadow-black/20">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-xs uppercase font-bold">
                <th className="p-5">Student Name</th>
                <th className="p-5">Email Address</th>
                <th className="p-5">Target Exam</th>
                <th className="p-5">Wallet Credit Balances</th>
                <th className="p-5">Enrolled Date</th>
                <th className="p-5 text-right">Credit Overrides</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-slate-300 text-sm">
              {filteredUsers.map((user) => (
                <tr key={user.id} className="hover:bg-slate-800/30 transition-colors">
                  <td className="p-5 font-bold text-slate-100">{user.name}</td>
                  <td className="p-5 text-slate-400 font-semibold">{user.email}</td>
                  <td className="p-5">
                    <span className="px-2.5 py-1 bg-slate-800 border border-slate-700 rounded-lg text-xs font-bold">
                      {user.targetExam}
                    </span>
                  </td>
                  <td className="p-5 font-semibold">
                    <div className="flex gap-2">
                      <span className="text-xs text-rose-400 bg-rose-500/10 px-2 py-0.5 rounded font-bold border border-rose-500/20">{user.ioeCredits} IOE</span>
                      <span className="text-xs text-blue-400 bg-blue-500/10 px-2 py-0.5 rounded font-bold border border-blue-500/20">{user.kuCredits} KU</span>
                      {user.comboCredits > 0 && <span className="text-xs text-teal-400 bg-teal-500/10 px-2 py-0.5 rounded font-bold border border-teal-500/20">{user.comboCredits} COMBO</span>}
                    </div>
                  </td>
                  <td className="p-5 text-slate-500 font-medium">{user.joinedDate}</td>
                  <td className="p-5 text-right">
                    <button
                      onClick={() => {
                        setSelectedUser(user);
                        setShowAdjustModal(true);
                      }}
                      className="inline-flex items-center gap-1.5 px-3.5 py-2 bg-slate-950 border border-slate-800 text-slate-400 font-bold rounded-xl hover:text-slate-200 transition-colors text-xs"
                    >
                      <ShieldAlert size={14} />
                      Adjust
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export default Users;
