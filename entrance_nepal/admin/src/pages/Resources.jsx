import React, { useState } from 'react';
import { Plus, Trash2, FolderOpen, AlertCircle } from 'lucide-react';

const mockResources = [
  { id: '1', title: 'IOE Physics Chapterwise Dynamics Formulas', examType: 'IOE', subject: 'Physics', type: 'PDF', year: 2024, fileSize: '1.2 MB' },
  { id: '2', title: 'KU Chemistry Solved Past Papers 2022', examType: 'KU', subject: 'Chemistry', type: 'PAST_PAPER', year: 2022, fileSize: '4.8 MB' },
  { id: '3', title: 'Entrance Integral Calculus Full Summaries', examType: 'ALL', subject: 'Maths', type: 'NOTE', year: 2024, fileSize: '850 KB' },
];

function Resources() {
  const [resources, setResources] = useState(mockResources);
  const [showUploadModal, setShowUploadModal] = useState(false);
  const [formData, setFormData] = useState({
    title: '',
    examType: 'IOE',
    subject: 'Physics',
    type: 'PDF',
    year: '2024',
  });

  const handleInputChange = (e) => {
    setFormData({ ...formData, [e.target.name]: e.target.value });
  };

  const handleUploadSubmit = (e) => {
    e.preventDefault();
    const newResource = {
      id: (resources.length + 1).toString(),
      title: formData.title,
      examType: formData.examType,
      subject: formData.subject,
      type: formData.type,
      year: parseInt(formData.year),
      fileSize: '1.5 MB', // default mock size
    };

    setResources([newResource, ...resources]);
    setShowUploadModal(false);
    // Reset Form
    setFormData({ title: '', examType: 'IOE', subject: 'Physics', type: 'PDF', year: '2024' });
  };

  const handleDelete = (id) => {
    if (window.confirm('Delete this resource from student study hubs?')) {
      setResources(resources.filter((r) => r.id !== id));
    }
  };

  return (
    <div className="space-y-10">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-extrabold text-slate-100">Study Guides Library</h1>
          <p className="text-slate-500 text-sm mt-1">Upload and manage free books, syllabuses, and notes served via CDN.</p>
        </div>
        <button
          onClick={() => setShowUploadModal(true)}
          className="flex items-center gap-2 px-5 py-3 bg-brand-red hover:bg-rose-700 text-white font-bold rounded-2xl shadow-lg shadow-brand-red/35 transition-all duration-200"
        >
          <Plus size={18} />
          Upload Study Guide
        </button>
      </div>

      {/* Upload Modal */}
      {showUploadModal && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-slate-900 border border-slate-800 rounded-3xl p-8 max-w-lg w-full relative">
            <h2 className="text-xl font-bold mb-6">Upload Study Material</h2>
            
            <form onSubmit={handleUploadSubmit} className="space-y-5">
              <div>
                <label className="block text-slate-400 text-sm font-semibold mb-2">Resource Title</label>
                <input
                  type="text"
                  name="title"
                  value={formData.title}
                  onChange={handleInputChange}
                  className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-4 py-3 text-slate-100 focus:outline-none focus:border-brand-red"
                  placeholder="e.g. Inorganic Chemistry Quick Revision Sheets"
                  required
                />
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Subject</label>
                  <select name="subject" value={formData.subject} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-3 py-2.5">
                    <option value="Physics">Physics</option>
                    <option value="Chemistry">Chemistry</option>
                    <option value="Maths">Maths</option>
                    <option value="English">English</option>
                  </select>
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Exam target</label>
                  <select name="examType" value={formData.examType} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-3 py-2.5">
                    <option value="IOE">IOE (TU)</option>
                    <option value="KU">KU</option>
                    <option value="ALL">ALL (Combo)</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Format</label>
                  <select name="type" value={formData.type} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-3 py-2.5">
                    <option value="PDF">PDF Guide</option>
                    <option value="NOTE">Quick Summary Note</option>
                    <option value="PAST_PAPER">Past Question Set</option>
                  </select>
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Release Year</label>
                  <input
                    type="number"
                    name="year"
                    value={formData.year}
                    onChange={handleInputChange}
                    className="w-full bg-slate-950 border border-slate-800 rounded-2xl px-3 py-2"
                    required
                  />
                </div>
              </div>

              <div>
                <label className="block text-slate-400 text-xs font-semibold mb-2">PDF Document File</label>
                <div className="border border-slate-800 rounded-2xl p-4 bg-slate-950 text-center hover:border-brand-red transition-all cursor-pointer relative">
                  <input type="file" accept=".pdf" className="absolute inset-0 opacity-0 cursor-pointer" required />
                  <span className="text-slate-400 text-xs font-medium">Click to select PDF file</span>
                </div>
              </div>

              <div className="flex gap-4 mt-6">
                <button
                  type="button"
                  onClick={() => setShowUploadModal(false)}
                  className="flex-1 py-3 bg-slate-850 rounded-2xl text-slate-400 font-bold hover:bg-slate-800"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="flex-1 py-3 bg-brand-red text-white font-bold rounded-2xl hover:bg-rose-700 shadow-lg"
                >
                  Publish Resource
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Resources Table */}
      <div className="bg-slate-900 border border-slate-800 rounded-3xl overflow-hidden shadow-lg shadow-black/20">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-xs uppercase font-bold">
                <th className="p-5">Resource Title</th>
                <th className="p-5">Subject</th>
                <th className="p-5">Exam Target</th>
                <th className="p-5">Type / Year</th>
                <th className="p-5">Filesize</th>
                <th className="p-5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-slate-300 text-sm">
              {resources.map((res) => (
                <tr key={res.id} className="hover:bg-slate-800/30 transition-colors">
                  <td className="p-5 font-bold text-slate-100 flex items-center gap-3">
                    <FolderOpen size={16} className="text-brand-red" />
                    {res.title}
                  </td>
                  <td className="p-5 font-semibold">{res.subject}</td>
                  <td className="p-5">
                    <span className={`px-2 py-0.5 rounded text-xs font-bold ${res.examType === 'IOE' ? 'bg-rose-500/10 text-rose-400 border border-rose-500/20' : res.examType === 'KU' ? 'bg-blue-500/10 text-blue-400 border border-blue-500/20' : 'bg-slate-850 text-slate-400'}`}>
                      {res.examType}
                    </span>
                  </td>
                  <td className="p-5 font-semibold">
                    <span className="block">{res.type}</span>
                    <span className="text-xs text-slate-500">Year {res.year}</span>
                  </td>
                  <td className="p-5 font-medium text-slate-400">{res.fileSize}</td>
                  <td className="p-5 text-right">
                    <button onClick={() => handleDelete(res.id)} className="p-2 bg-red-950/20 border border-red-900/30 rounded-lg text-red-400 hover:bg-red-950/40">
                      <Trash2 size={16} />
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

export default Resources;
