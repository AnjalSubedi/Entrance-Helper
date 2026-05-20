import React, { useState } from 'react';
import { Plus, Upload, Trash2, Edit } from 'lucide-react';

const mockQuestions = [
  { id: '1', examType: 'IOE', subject: 'Physics', chapter: 'Mechanics', difficulty: 'HARD', year: 2023, questionText: 'A block of mass m is placed on a smooth wedge of inclination theta...', optionA: 'g sin theta', optionB: 'g cos theta', optionC: 'g tan theta', optionD: 'g cot theta', answerIndex: 2, explanation: 'Using equations of relative motion on smooth wedges.' },
  { id: '2', examType: 'IOE', subject: 'Maths', chapter: 'Calculus', difficulty: 'MEDIUM', year: 2022, questionText: 'Evaluate the limit of (sin x / x) as x approaches zero...', optionA: '0', optionB: '1', optionC: 'Infinity', optionD: 'Undefined', answerIndex: 1, explanation: 'Standard limit definition.' },
  { id: '3', examType: 'KU', subject: 'Chemistry', chapter: 'Physical Chemistry', difficulty: 'EASY', year: 2024, questionText: 'Which of the following is the correct expression for Boyle\'s Law?', optionA: 'PV = K', optionB: 'P/V = K', optionC: 'V/P = K', optionD: 'PV = nRT', answerIndex: 0, explanation: 'Pressure is inversely proportional to volume at constant temperature.' },
];

function Questions() {
  const [questions, setQuestions] = useState(mockQuestions);
  const [showAddModal, setShowAddModal] = useState(false);
  const [isBulkImport, setIsBulkImport] = useState(false);

  // Form States
  const [formData, setFormData] = useState({
    examType: 'IOE',
    subject: 'Physics',
    chapter: '',
    difficulty: 'MEDIUM',
    year: '2024',
    questionText: '',
    optionA: '',
    optionB: '',
    optionC: '',
    optionD: '',
    answerIndex: '0',
    explanation: '',
  });

  const handleInputChange = (e) => {
    setFormData({ ...formData, [e.target.name]: e.target.value });
  };

  const handleAddQuestionSubmit = (e) => {
    e.preventDefault();
    const newQuestion = {
      id: (questions.length + 1).toString(),
      ...formData,
      year: parseInt(formData.year),
      answerIndex: parseInt(formData.answerIndex),
    };
    setQuestions([newQuestion, ...questions]);
    setShowAddModal(false);
    // Reset Form
    setFormData({
      examType: 'IOE',
      subject: 'Physics',
      chapter: '',
      difficulty: 'MEDIUM',
      year: '2024',
      questionText: '',
      optionA: '',
      optionB: '',
      optionC: '',
      optionD: '',
      answerIndex: '0',
      explanation: '',
    });
  };

  const handleDelete = (id) => {
    if (window.confirm('Delete this question from exam repositories?')) {
      setQuestions(questions.filter((q) => q.id !== id));
    }
  };

  const handleCSVUpload = (e) => {
    const file = e.target.files[0];
    if (file) {
      alert(`CSV file "${file.name}" received successfully! Parsing 100 questions...`);
      setIsBulkImport(false);
    }
  };

  return (
    <div className="space-y-10">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-extrabold text-slate-100">Questions Hub</h1>
          <p className="text-slate-500 text-sm mt-1">Manage mock sets questions database with single entries or bulk CSVs.</p>
        </div>
        <div className="flex items-center gap-3">
          <button
            onClick={() => setIsBulkImport(true)}
            className="flex items-center gap-2 px-5 py-3 bg-slate-900 border border-slate-800 text-slate-300 font-bold rounded-2xl hover:bg-slate-800 transition-all duration-200"
          >
            <Upload size={18} />
            Bulk CSV Upload
          </button>
          <button
            onClick={() => setShowAddModal(true)}
            className="flex items-center gap-2 px-5 py-3 bg-brand-red hover:bg-rose-700 text-white font-bold rounded-2xl shadow-lg shadow-brand-red/35 transition-all duration-200"
          >
            <Plus size={18} />
            Add Single Question
          </button>
        </div>
      </div>

      {/* CSV Bulk Modal */}
      {isBulkImport && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-slate-900 border border-slate-800 rounded-3xl p-8 max-w-lg w-full relative">
            <h2 className="text-xl font-bold mb-4">Bulk Import Questions</h2>
            <p className="text-slate-400 text-sm mb-6">
              Please upload a CSV file targeting the correct exam model matching this column hierarchy:
              <code className="block bg-slate-950 p-3 rounded-xl mt-3 text-brand-red text-xs select-all">
                examType,subject,chapter,difficulty,year,questionText,optionA,optionB,optionC,optionD,answerIndex,explanation
              </code>
            </p>
            <div className="border-2 border-dashed border-slate-800 rounded-2xl p-8 text-center hover:border-brand-red transition-colors relative">
              <input
                type="file"
                accept=".csv"
                onChange={handleCSVUpload}
                className="absolute inset-0 opacity-0 cursor-pointer"
              />
              <Upload className="mx-auto text-slate-500 mb-3" size={32} />
              <span className="block text-slate-300 font-bold text-sm">Select CSV File</span>
              <span className="block text-slate-500 text-xs mt-1">Filesize limit 5 MB</span>
            </div>
            <button
              onClick={() => setIsBulkImport(false)}
              className="mt-6 w-full py-3 bg-slate-800 rounded-2xl text-slate-400 font-bold hover:bg-slate-700 transition-colors"
            >
              Cancel
            </button>
          </div>
        </div>
      )}

      {/* Add Single Modal */}
      {showAddModal && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center p-4 overflow-y-auto">
          <div className="bg-slate-900 border border-slate-800 rounded-3xl p-8 max-w-2xl w-full my-8 max-h-[85vh] overflow-y-auto relative">
            <h2 className="text-xl font-bold mb-6">Create Exam Question</h2>
            
            <form onSubmit={handleAddQuestionSubmit} className="space-y-6">
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Exam Board</label>
                  <select name="examType" value={formData.examType} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2.5">
                    <option value="IOE">IOE (TU)</option>
                    <option value="KU">KU</option>
                  </select>
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Subject</label>
                  <select name="subject" value={formData.subject} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2.5">
                    <option value="Physics">Physics</option>
                    <option value="Chemistry">Chemistry</option>
                    <option value="Maths">Maths</option>
                    <option value="English">English</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-4">
                <div className="col-span-2">
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Chapter</label>
                  <input type="text" name="chapter" value={formData.chapter} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2" placeholder="e.g. Thermodynamics" required />
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Year</label>
                  <input type="number" name="year" value={formData.year} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2" required />
                </div>
              </div>

              <div>
                <label className="block text-slate-400 text-xs font-semibold mb-2">Question Text</label>
                <textarea name="questionText" value={formData.questionText} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2 h-20" placeholder="Type question description..." required />
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Option A</label>
                  <input type="text" name="optionA" value={formData.optionA} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2" required />
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Option B</label>
                  <input type="text" name="optionB" value={formData.optionB} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2" required />
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Option C</label>
                  <input type="text" name="optionC" value={formData.optionC} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2" required />
                </div>
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Option D</label>
                  <input type="text" name="optionD" value={formData.optionD} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2" required />
                </div>
              </div>

              <div className="grid grid-cols-3 gap-4">
                <div>
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Correct Option</label>
                  <select name="answerIndex" value={formData.answerIndex} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2.5">
                    <option value="0">Option A</option>
                    <option value="1">Option B</option>
                    <option value="2">Option C</option>
                    <option value="3">Option D</option>
                  </select>
                </div>
                <div className="col-span-2">
                  <label className="block text-slate-400 text-xs font-semibold mb-2">Difficulty</label>
                  <select name="difficulty" value={formData.difficulty} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2.5">
                    <option value="EASY">EASY</option>
                    <option value="MEDIUM">MEDIUM</option>
                    <option value="HARD">HARD</option>
                  </select>
                </div>
              </div>

              <div>
                <label className="block text-slate-400 text-xs font-semibold mb-2">Mentor Explanation</label>
                <textarea name="explanation" value={formData.explanation} onChange={handleInputChange} className="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2 h-20" placeholder="Type solution explanation..." required />
              </div>

              <div className="flex gap-4">
                <button type="button" onClick={() => setShowAddModal(false)} className="flex-1 py-3 bg-slate-800 rounded-xl text-slate-400 font-bold hover:bg-slate-700">Cancel</button>
                <button type="submit" className="flex-1 py-3 bg-brand-red text-white font-bold rounded-xl hover:bg-rose-700 shadow-lg">Save Question</button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Questions Database Table */}
      <div className="bg-slate-900 border border-slate-800 rounded-3xl overflow-hidden shadow-lg shadow-black/20">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-xs uppercase font-bold">
                <th className="p-5">Exam</th>
                <th className="p-5">Subject</th>
                <th className="p-5">Chapter & Year</th>
                <th className="p-5 w-2/5">Question Details</th>
                <th className="p-5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-slate-300 text-sm">
              {questions.map((q) => (
                <tr key={q.id} className="hover:bg-slate-800/30 transition-colors">
                  <td className="p-5">
                    <span className={`px-2.5 py-1 rounded-lg text-xs font-bold ${q.examType === 'IOE' ? 'bg-rose-500/10 text-rose-400 border border-rose-500/20' : 'bg-blue-500/10 text-blue-400 border border-blue-500/20'}`}>
                      {q.examType}
                    </span>
                  </td>
                  <td className="p-5 font-semibold text-slate-100">{q.subject}</td>
                  <td className="p-5">
                    <span className="block font-medium">{q.chapter}</span>
                    <span className="text-xs text-slate-500">Year {q.year}</span>
                  </td>
                  <td className="p-5">
                    <p className="line-clamp-2 text-slate-300 font-medium leading-relaxed">{q.questionText}</p>
                    <span className="text-xs text-brand-red font-semibold block mt-1">Ans Index: Option {String.fromCharCode(65 + q.answerIndex)}</span>
                  </td>
                  <td className="p-5 text-right">
                    <div className="flex items-center justify-end gap-3">
                      <button className="p-2 bg-slate-950 border border-slate-800 rounded-lg text-slate-400 hover:text-slate-200">
                        <Edit size={16} />
                      </button>
                      <button onClick={() => handleDelete(q.id)} className="p-2 bg-red-950/20 border border-red-900/30 rounded-lg text-red-400 hover:bg-red-950/40">
                        <Trash2 size={16} />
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

export default Questions;
