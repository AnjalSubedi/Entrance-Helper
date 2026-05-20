import React, { useState } from 'react';
import { Trophy, Medal, Search } from 'lucide-react';

const mockRankings = [
  { rank: 1, name: 'Anjal Subedi', avgScore: 92.4, testsCount: 14, examType: 'IOE' },
  { rank: 2, name: 'Gaurav Poudel', avgScore: 89.8, testsCount: 12, examType: 'KU' },
  { rank: 3, name: 'Sujita Adhikari', avgScore: 86.5, testsCount: 15, examType: 'IOE' },
  { rank: 4, name: 'Student #42901', avgScore: 84.2, testsCount: 10, examType: 'IOE' },
  { rank: 5, name: 'Student #28103', avgScore: 81.6, testsCount: 9, examType: 'KU' },
];

function Leaderboard() {
  const [rankings] = useState(mockRankings);
  const [examFilter, setExamFilter] = useState('ALL');

  const filteredRankings = rankings.filter((r) => {
    if (examFilter === 'ALL') return true;
    return r.examType === examFilter;
  });

  const getMedalColor = (rank) => {
    switch (rank) {
      case 1:
        return 'text-yellow-400 bg-yellow-500/10 border-yellow-500/20';
      case 2:
        return 'text-slate-300 bg-slate-300/10 border-slate-300/20';
      case 3:
        return 'text-amber-600 bg-amber-600/10 border-amber-600/20';
      default:
        return 'text-slate-500 bg-slate-500/5 border-slate-500/10';
    }
  };

  return (
    <div className="space-y-10">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-extrabold text-slate-100">Competitive Leaderboard</h1>
          <p className="text-slate-500 text-sm mt-1">Audit academic competitive rankings across students attempting mock tests.</p>
        </div>
        <select
          value={examFilter}
          onChange={(e) => setExamFilter(e.target.value)}
          className="bg-slate-900 border border-slate-800 rounded-2xl px-4 py-3 text-sm text-slate-300 font-bold focus:outline-none"
        >
          <option value="ALL">All Boards</option>
          <option value="IOE">IOE (TU)</option>
          <option value="KU">KU</option>
        </select>
      </div>

      {/* Leaderboard Table */}
      <div className="bg-slate-900 border border-slate-800 rounded-3xl overflow-hidden shadow-lg shadow-black/20">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-xs uppercase font-bold">
                <th className="p-5 w-24">Rank</th>
                <th className="p-5">Student Name</th>
                <th className="p-5">Exam Type</th>
                <th className="p-5">Average Score</th>
                <th className="p-5">Tests Attempted</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-slate-300 text-sm">
              {filteredRankings.map((user) => (
                <tr key={user.rank} className="hover:bg-slate-800/30 transition-colors">
                  <td className="p-5">
                    <span className={`inline-flex items-center justify-center w-8 h-8 rounded-full border font-bold text-sm ${getMedalColor(user.rank)}`}>
                      {user.rank <= 3 ? <Medal size={16} /> : user.rank}
                    </span>
                  </td>
                  <td className="p-5 font-bold text-slate-100 flex items-center gap-2">
                    {user.rank === 1 && <Trophy size={16} className="text-yellow-400" />}
                    {user.name}
                  </td>
                  <td className="p-5">
                    <span className={`px-2 py-0.5 rounded text-xs font-bold ${user.examType === 'IOE' ? 'bg-rose-500/10 text-rose-400 border border-rose-500/20' : 'bg-blue-500/10 text-blue-400 border border-blue-500/20'}`}>
                      {user.examType}
                    </span>
                  </td>
                  <td className="p-5 font-bold text-emerald-400">{user.avgScore}%</td>
                  <td className="p-5 text-slate-500 font-semibold">{user.testsCount} Mock Papers</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export default Leaderboard;
