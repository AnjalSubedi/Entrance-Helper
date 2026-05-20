import React, { useState } from 'react';
import { Plus, Bell, Eye, EyeOff } from 'lucide-react';

const mockTests = [
  { id: '1', title: 'IOE Physics & Maths Master Set 1', examType: 'IOE', questionCount: 100, isFree: true, isPublished: true, createdAt: '2026-05-10' },
  { id: '2', title: 'KU Chemistry Full Syllabus Set A', examType: 'KU', questionCount: 100, isFree: false, isPublished: true, createdAt: '2026-05-15' },
  { id: '3', title: 'IOE Comprehensive Mock Set 5', examType: 'IOE', questionCount: 100, isFree: false, isPublished: false, createdAt: '2026-05-19' },
];

function Tests() {
  const [tests, setTests] = useState(mockTests);
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [formData, setFormData] = useState({
    title: '',
    examType: 'IOE',
    isFree: false,
  });

  const handleInputChange = (e) => {
    const val = e.target.type === 'checkbox' ? e.target.checked : e.target.value;
    setFormData({ ...formData, [e.target.name]: val });
  };

  const handleCreateTestSubmit = (e) => {
    e.preventDefault();
    const newTest = {
      id: (tests.length + 1).toString(),
      title: formData.title,
      examType: formData.examType,
      questionCount: 100, // standard mock test set length
      isFree: formData.isFree,
      isPublished: false,
      createdAt: new Date().toISOString().split('T')[0],
    };

    setTests([...tests, newTest]);
    setShowCreateModal(false);
    // Reset Form
    setFormData({ title: '', examType: 'IOE', isFree: false });
  };

  const togglePublish = (id) => {
    setTests(
      tests.map((t) => {
        if (t.id === id) {
          const updatedPublishState = !t.isPublished;
          if (updatedPublishState) {
            // Trigger push notification mockup alert
            alert(
              `🔔 Push Notification Dispatched to Students!\n` +
              `Title: New Mock Test Published!\n` +
              `Body: A brand new ${t.examType} mock test is available: "${t.title}". Log in and practice now!`
            );
          }
          return { ...t, isPublished: updatedPublishState };
        }
        return t;
      })
    );
  };

  return (
    <div className="space-y-10">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-extrabold text-slate-100">Test Sets Center</h1>
          <p className="text-slate-500 text-sm mt-1">Design full syllabus preparation packages and broadcast push alerts.</p>
        </div>
        <button
          onClick={() => setShowCreateModal(true)}
          className="flex items-center gap-2 px-5 py-3 bg-brand-red hover:bg-rose-700 text-white font-bold rounded-2xl shadow-lg shadow-brand-red/35 transition-all duration-200"
        >
          <Plus size={18} />
          Create Test Set
        </button>
      </div>

      {/* Create Modal */}
      {showCreateModal && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-slate-900 border border-slate-800 rounded-3xl p-8 max-w-lg w-full relative">
            <h2 className="text-xl font-bold mb-6">Create Mock Exam Set</h2>
            
            <form onSubmit={handleCreateTestSubmit} className="space-y-6">
              <div>
                <label className="block text-slate-400 text-sm font-semibold mb-2">Set Title</label>
                <input
                  type="text"
                  name="title"
                  value={formData.title}
                  onChange={handleInputChange}
                  className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100 focus:outline-none focus:border-brand-red focus:ring-1 focus:ring-brand-red"
                  placeholder="e.g. IOE Full Mock Syllabus Set 10"
                  required
                />
              </div>

              <div>
                <label className="block text-slate-400 text-sm font-semibold mb-2">Exam Board Type</label>
                <select
                  name="examType"
                  value={formData.examType}
                  onChange={handleInputChange}
                  className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100 focus:outline-none focus:border-brand-red"
                >
                  <option value="IOE">IOE (TU)</option>
                  <option value="KU">KU</option>
                </select>
              </div>

              <div className="flex items-center gap-3">
                <input
                  type="checkbox"
                  name="isFree"
                  checked={formData.isFree}
                  onChange={handleInputChange}
                  className="w-5 h-5 rounded accent-brand-red bg-slate-950 border-slate-800"
                  id="isFree"
                />
                <label htmlFor="isFree" className="text-slate-300 text-sm font-semibold select-none cursor-pointer">
                  Mark as Free Set (Unlimited student access)
                </label>
              </div>

              <div className="flex gap-4 mt-8">
                <button
                  type="button"
                  onClick={() => setShowCreateModal(false)}
                  className="flex-1 py-3.5 bg-slate-850 rounded-2xl text-slate-400 font-bold hover:bg-slate-800"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="flex-1 py-3.5 bg-brand-red text-white font-bold rounded-2xl hover:bg-rose-700 shadow-lg shadow-brand-red/35"
                >
                  Assemble Set
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Tests Lists */}
      <div className="bg-slate-900 border border-slate-800 rounded-3xl overflow-hidden shadow-lg shadow-black/20">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-xs uppercase font-bold">
                <th className="p-5">Set Title</th>
                <th className="p-5">Exam Type</th>
                <th className="p-5">Questions Count</th>
                <th className="p-5">Pricing Type</th>
                <th className="p-5">Release Date</th>
                <th className="p-5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-slate-300 text-sm">
              {tests.map((test) => (
                <tr key={test.id} className="hover:bg-slate-800/30 transition-colors">
                  <td className="p-5 font-bold text-slate-100">{test.title}</td>
                  <td className="p-5">
                    <span className={`px-2.5 py-1 rounded-lg text-xs font-bold ${test.examType === 'IOE' ? 'bg-rose-500/10 text-rose-400 border border-rose-500/20' : 'bg-blue-500/10 text-blue-400 border border-blue-500/20'}`}>
                      {test.examType}
                    </span>
                  </td>
                  <td className="p-5 font-semibold">{test.questionCount} MCQs</td>
                  <td className="p-5 font-medium">
                    {test.isFree ? (
                      <span className="text-emerald-400 bg-emerald-500/10 px-2 py-0.5 rounded border border-emerald-500/20 text-xs">Free Set</span>
                    ) : (
                      <span className="text-amber-400 bg-amber-500/10 px-2 py-0.5 rounded border border-amber-500/20 text-xs">1 Credit</span>
                    )}
                  </td>
                  <td className="p-5 text-slate-500 font-medium">{test.createdAt}</td>
                  <td className="p-5 text-right">
                    <div className="flex items-center justify-end gap-3">
                      <button
                        onClick={() => togglePublish(test.id)}
                        className={`p-2 rounded-lg border transition-all duration-200 ${
                          test.isPublished
                            ? 'bg-emerald-950/20 border-emerald-900/30 text-emerald-400 hover:bg-emerald-950/40'
                            : 'bg-slate-950 border-slate-800 text-slate-400 hover:text-slate-200'
                        }`}
                        title={test.isPublished ? 'Published' : 'Publish and Notify Students'}
                      >
                        {test.isPublished ? <Eye size={16} /> : <EyeOff size={16} />}
                      </button>
                    </div>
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

export default Tests;
