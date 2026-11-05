import React, { useState } from 'react';
import { 
  ChevronLeft, 
  MessageSquare, 
  Phone, 
  CalendarPlus, 
  Clock, 
  CheckCircle, 
  AlertCircle, 
  TrendingDown, 
  TrendingUp, 
  FileText, 
  Plus, 
  Activity,
  Edit2
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { TopAppBar } from '../mobile/TopAppBar';

interface ClientDetailScreenProps {
  clientId: string;
}

export const ClientDetailScreen: React.FC<ClientDetailScreenProps> = ({ clientId }) => {
  const { 
    clients, 
    sessions, 
    theme, 
    setSelectedClientId, 
    openCreateSession, 
    setActiveSessionDetailId,
    addClientCoachingNote,
    showToast,
    updateClient
  } = useAtlas();

  const isDark = theme === 'dark';
  const client = clients.find(c => c.id === clientId);

  const [activeTab, setActiveTab] = useState<'overview' | 'history' | 'progress' | 'notes'>('overview');
  const [newNoteText, setNewNoteText] = useState('');
  const [isEditingNotes, setIsEditingNotes] = useState(false);

  if (!client) {
    return (
      <div className="p-8 text-center">
        <p className="text-sm">Client not found.</p>
        <button
          onClick={() => setSelectedClientId(null)}
          className="mt-4 px-4 py-2 text-xs font-semibold underline"
        >
          Back to Directory
        </button>
      </div>
    );
  }

  // Client sessions
  const clientSessions = sessions
    .filter(s => s.clientId === client.id)
    .sort((a, b) => (b.date + b.startTime).localeCompare(a.date + a.startTime));

  const upcomingSessions = clientSessions.filter(
    s => s.status === 'upcoming' || s.status === 'in_progress'
  );
  const pastSessions = clientSessions.filter(
    s => s.status === 'completed' || s.status === 'cancelled' || s.status === 'no_show'
  );

  const nextSession = upcomingSessions[upcomingSessions.length - 1];

  const handleAddNote = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newNoteText.trim()) return;
    addClientCoachingNote(client.id, newNoteText.trim());
    setNewNoteText('');
    setIsEditingNotes(false);
  };

  // Weight history calculation
  const weightHistory = client.weightHistory || [];
  const latestWeight = weightHistory.length > 0 ? weightHistory[weightHistory.length - 1].weightKg : null;
  const initialWeight = weightHistory.length > 0 ? weightHistory[0].weightKg : null;
  const weightDelta = (latestWeight && initialWeight) ? (latestWeight - initialWeight).toFixed(1) : null;

  // Measurements comparison
  const measurements = client.measurements || [];
  const latestMeasurement = measurements.length > 0 ? measurements[measurements.length - 1] : null;
  const baselineMeasurement = measurements.length > 1 ? measurements[0] : null;

  return (
    <div className="flex flex-col pb-24">
      <TopAppBar
        title={client.name}
        subtitle="Client Profile"
        showBack
        onBack={() => setSelectedClientId(null)}
        rightAction={
          <button
            onClick={() => openCreateSession(client.id)}
            className="min-h-[44px] min-w-[44px] flex items-center justify-center -mr-2 text-xs font-bold font-mono hover:opacity-80 active:scale-95"
            title="Book Session"
          >
            <CalendarPlus className="w-5 h-5 stroke-[2.2]" />
          </button>
        }
      />

      {/* Profile Header */}
      <section className="px-5 pt-4 pb-3">
        <div className="flex items-start justify-between gap-3">
          <div className="flex items-center gap-3.5">
            {/* Initials Badge */}
            <div
              className={`w-14 h-14 rounded-2xl flex items-center justify-center font-extrabold text-lg shrink-0 border ${
                isDark
                  ? 'bg-[#181818] border-[#2A2A2A] text-white'
                  : 'bg-[#EFEFED] border-[#D8D8D5] text-black'
              }`}
            >
              {client.name
                .split(' ')
                .map(n => n[0])
                .join('')
                .slice(0, 2)}
            </div>

            <div>
              <div className="flex items-center gap-2">
                <h2 className="text-lg font-bold tracking-tight">
                  {client.name}
                </h2>
                <span
                  className={`text-[9px] font-mono uppercase tracking-wider px-2 py-0.5 rounded font-bold ${
                    client.status === 'active'
                      ? 'bg-black/10 dark:bg-white/10 text-current'
                      : client.status === 'on_hold'
                        ? 'bg-amber-500/10 text-amber-500'
                        : 'bg-[#333333] text-[#777777]'
                  }`}
                >
                  {client.status.replace('_', ' ')}
                </span>
              </div>
              <p className="text-xs text-[#777777] mt-0.5">
                {client.experience} Athlete · Joined {client.joinDate}
              </p>
              <p className="text-xs font-medium text-current mt-1 truncate max-w-[220px]">
                {client.goal}
              </p>
            </div>
          </div>
        </div>

        {/* Quick Contact & Action Buttons */}
        <div className="grid grid-cols-3 gap-2 mt-4">
          <button
            onClick={() => showToast(`Message sent to ${client.phone}`)}
            className={`min-h-[42px] flex items-center justify-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium border transition-colors ${
              isDark
                ? 'bg-[#141414] hover:bg-[#1E1E1E] border-[#262626]'
                : 'bg-[#F7F7F5] hover:bg-[#EFEFED] border-[#E3E3E0]'
            }`}
          >
            <MessageSquare className="w-3.5 h-3.5" />
            <span>Message</span>
          </button>

          <button
            onClick={() => showToast(`Dialing ${client.phone}...`)}
            className={`min-h-[42px] flex items-center justify-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium border transition-colors ${
              isDark
                ? 'bg-[#141414] hover:bg-[#1E1E1E] border-[#262626]'
                : 'bg-[#F7F7F5] hover:bg-[#EFEFED] border-[#E3E3E0]'
            }`}
          >
            <Phone className="w-3.5 h-3.5" />
            <span>Call</span>
          </button>

          <button
            onClick={() => openCreateSession(client.id)}
            className="min-h-[42px] flex items-center justify-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-black text-white dark:bg-white dark:text-black transition-transform active:scale-95"
          >
            <CalendarPlus className="w-3.5 h-3.5" />
            <span>Book</span>
          </button>
        </div>
      </section>

      {/* Section Tabs */}
      <section className="px-5 border-b border-current/10">
        <div className="flex items-center justify-between text-xs font-semibold">
          {[
            { id: 'overview', label: 'Overview' },
            { id: 'history', label: 'History' },
            { id: 'progress', label: 'Progress' },
            { id: 'notes', label: 'Coaching' }
          ].map(tab => (
            <button
              key={tab.id}
              onClick={() => setActiveTab(tab.id as any)}
              className={`pb-2.5 pt-1.5 border-b-2 transition-all ${
                activeTab === tab.id
                  ? isDark
                    ? 'border-white text-white font-bold'
                    : 'border-black text-black font-bold'
                  : 'border-transparent text-[#777777] hover:text-current'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>
      </section>

      {/* Tab Content: OVERVIEW */}
      {activeTab === 'overview' && (
        <section className="px-5 pt-4 space-y-4">
          {/* Adherence KPI Strip */}
          <div
            className={`grid grid-cols-3 rounded-xl border p-3 text-center ${
              isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-[#F7F7F5] border-[#E3E3E0]'
            }`}
          >
            <div>
              <span className="text-[10px] uppercase tracking-wider text-[#777777]">
                Attendance
              </span>
              <p className="text-lg font-bold font-mono mt-0.5 tabular-nums">
                {client.stats.attendanceRatePct}%
              </p>
            </div>
            <div className="border-l border-current/10">
              <span className="text-[10px] uppercase tracking-wider text-[#777777]">
                Sessions
              </span>
              <p className="text-lg font-bold font-mono mt-0.5 tabular-nums">
                {client.stats.totalSessions}
              </p>
            </div>
            <div className="border-l border-current/10">
              <span className="text-[10px] uppercase tracking-wider text-[#777777]">
                Streak
              </span>
              <p className="text-lg font-bold font-mono mt-0.5 tabular-nums">
                {client.stats.streakWeeks}w
              </p>
            </div>
          </div>

          {/* Upcoming Session Box */}
          <div>
            <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777] mb-2">
              Next Scheduled Session
            </h3>
            {nextSession ? (
              <div
                onClick={() => setActiveSessionDetailId(nextSession.id)}
                className={`p-3.5 rounded-xl border cursor-pointer transition-all ${
                  isDark
                    ? 'bg-[#141414] hover:bg-[#1A1A1A] border-[#222222]'
                    : 'bg-white hover:bg-[#F9F9F8] border-[#E8E8E5]'
                }`}
              >
                <div className="flex items-center justify-between mb-1">
                  <span className="text-xs font-mono font-bold">
                    {nextSession.date} · {nextSession.startTime}
                  </span>
                  <span className="text-[10px] font-mono uppercase bg-white/10 px-1.5 py-0.5 rounded">
                    {nextSession.durationMin} min
                  </span>
                </div>
                <h4 className="text-sm font-bold">{nextSession.title}</h4>
                <p className="text-xs text-[#777777] mt-0.5">{nextSession.sessionType}</p>
              </div>
            ) : (
              <div
                className={`p-4 rounded-xl border text-center ${
                  isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-[#F7F7F5] border-[#E3E3E0]'
                }`}
              >
                <p className="text-xs text-[#777777]">No upcoming session booked.</p>
                <button
                  onClick={() => openCreateSession(client.id)}
                  className="mt-2 text-xs font-bold underline"
                >
                  Schedule Next Appointment
                </button>
              </div>
            )}
          </div>

          {/* Medical / Restrictions Alert if exists */}
          {client.restrictions && (
            <div className="p-3.5 rounded-xl border border-current/15 bg-current/5 text-xs">
              <div className="flex items-center gap-1.5 font-bold mb-1">
                <AlertCircle className="w-3.5 h-3.5" />
                <span>Coaching Restriction / Injury Flag</span>
              </div>
              <p className="text-[11px] text-[#777777] leading-relaxed">
                {client.restrictions}
              </p>
            </div>
          )}

          {/* Training Focus & Contact details */}
          <div
            className={`p-3.5 rounded-xl border space-y-2 text-xs ${
              isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-white border-[#E8E8E5]'
            }`}
          >
            <h4 className="font-bold text-xs uppercase tracking-wider text-[#777777]">
              Athlete Contact & Dossier
            </h4>
            <div className="flex justify-between py-1 border-b border-current/5">
              <span className="text-[#777777]">Email</span>
              <span className="font-mono">{client.email}</span>
            </div>
            <div className="flex justify-between py-1 border-b border-current/5">
              <span className="text-[#777777]">Phone</span>
              <span className="font-mono">{client.phone}</span>
            </div>
            <div className="flex justify-between py-1 border-b border-current/5">
              <span className="text-[#777777]">Experience Level</span>
              <span className="font-semibold">{client.experience}</span>
            </div>
            <div className="flex justify-between py-1">
              <span className="text-[#777777]">Joined ATLAS</span>
              <span className="font-mono">{client.joinDate}</span>
            </div>
          </div>
        </section>
      )}

      {/* Tab Content: HISTORY */}
      {activeTab === 'history' && (
        <section className="px-5 pt-4 space-y-3">
          <div className="flex items-center justify-between">
            <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
              Session Attendance ({clientSessions.length})
            </h3>
          </div>

          {clientSessions.length === 0 ? (
            <p className="text-xs text-[#777777] italic py-6 text-center">
              No session records found.
            </p>
          ) : (
            <div className="space-y-2">
              {clientSessions.map(session => (
                <div
                  key={session.id}
                  onClick={() => setActiveSessionDetailId(session.id)}
                  className={`p-3 rounded-xl border cursor-pointer transition-all ${
                    isDark
                      ? 'bg-[#111111] hover:bg-[#161616] border-[#1E1E1E]'
                      : 'bg-white hover:bg-[#F9F9F8] border-[#E8E8E5]'
                  }`}
                >
                  <div className="flex items-center justify-between text-xs mb-1">
                    <span className="font-mono font-bold">
                      {session.date} · {session.startTime}
                    </span>
                    <span
                      className={`text-[9px] font-mono uppercase px-1.5 py-0.5 rounded ${
                        session.status === 'completed'
                          ? 'bg-black/10 dark:bg-white/10 font-bold'
                          : 'bg-[#333333] text-[#777777]'
                      }`}
                    >
                      {session.status}
                    </span>
                  </div>
                  <h4 className="text-xs font-bold">{session.title}</h4>
                  {session.notes && (
                    <p className="text-[11px] text-[#777777] mt-1 italic">
                      "{session.notes}"
                    </p>
                  )}
                </div>
              ))}
            </div>
          )}
        </section>
      )}

      {/* Tab Content: PROGRESS */}
      {activeTab === 'progress' && (
        <section className="px-5 pt-4 space-y-4">
          {/* Weight History Section */}
          <div
            className={`p-4 rounded-xl border ${
              isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-white border-[#E8E8E5]'
            }`}
          >
            <div className="flex items-center justify-between mb-2">
              <div>
                <span className="text-[10px] uppercase tracking-wider text-[#777777]">
                  Current Weight
                </span>
                <div className="flex items-baseline gap-2 mt-0.5">
                  <span className="text-2xl font-bold font-mono">
                    {latestWeight ? `${latestWeight} kg` : 'N/A'}
                  </span>
                  {weightDelta && (
                    <span
                      className={`text-xs font-mono flex items-center ${
                        Number(weightDelta) < 0 ? 'text-white/80' : 'text-white/80'
                      }`}
                    >
                      {Number(weightDelta) > 0 ? `+${weightDelta} kg` : `${weightDelta} kg`}
                    </span>
                  )}
                </div>
              </div>

              <span className="text-[11px] font-mono text-[#777777]">
                Baseline: {initialWeight} kg
              </span>
            </div>

            {/* Clean SVG Weight Trend Line */}
            {weightHistory.length > 1 && (
              <div className="mt-3 pt-3 border-t border-current/10">
                <p className="text-[10px] text-[#777777] uppercase tracking-wider mb-2">
                  Historical Weight Progression
                </p>
                <div className="h-24 w-full flex items-end gap-2 pt-2">
                  {weightHistory.map((item, idx) => {
                    const minW = Math.min(...weightHistory.map(w => w.weightKg)) - 1;
                    const maxW = Math.max(...weightHistory.map(w => w.weightKg)) + 1;
                    const heightPct = ((item.weightKg - minW) / (maxW - minW)) * 100;

                    return (
                      <div
                        key={idx}
                        className="flex-1 flex flex-col items-center justify-end h-full group"
                      >
                        <span className="text-[9px] font-mono opacity-0 group-hover:opacity-100 transition-opacity mb-1">
                          {item.weightKg}
                        </span>
                        <div
                          style={{ height: `${Math.max(15, heightPct)}%` }}
                          className={`w-full rounded-t transition-all ${
                            idx === weightHistory.length - 1
                              ? isDark ? 'bg-white' : 'bg-black'
                              : isDark ? 'bg-[#333333]' : 'bg-[#CCCCCC]'
                          }`}
                        />
                        <span className="text-[8px] font-mono text-[#777777] mt-1 truncate">
                          {item.date.slice(5)}
                        </span>
                      </div>
                    );
                  })}
                </div>
              </div>
            )}
          </div>

          {/* Body Measurements Table */}
          <div
            className={`p-4 rounded-xl border ${
              isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-white border-[#E8E8E5]'
            }`}
          >
            <div className="flex items-center justify-between mb-3">
              <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
                Body Measurements & Composition
              </h3>
              {latestMeasurement && (
                <span className="text-[10px] font-mono text-[#777777]">
                  As of {latestMeasurement.date}
                </span>
              )}
            </div>

            {latestMeasurement ? (
              <div className="space-y-2 text-xs">
                <div className="grid grid-cols-3 py-1 font-mono text-[10px] uppercase text-[#777777] border-b border-current/10">
                  <span>Metric</span>
                  <span className="text-center">Baseline</span>
                  <span className="text-right">Latest</span>
                </div>

                <div className="grid grid-cols-3 py-1 border-b border-current/5">
                  <span className="font-medium">Body Fat %</span>
                  <span className="text-center font-mono text-[#777777]">
                    {baselineMeasurement?.bodyFatPct ?? '-'}%
                  </span>
                  <span className="text-right font-mono font-bold">
                    {latestMeasurement.bodyFatPct}%
                  </span>
                </div>

                <div className="grid grid-cols-3 py-1 border-b border-current/5">
                  <span className="font-medium">Waist</span>
                  <span className="text-center font-mono text-[#777777]">
                    {baselineMeasurement?.waistCm ?? '-'} cm
                  </span>
                  <span className="text-right font-mono font-bold">
                    {latestMeasurement.waistCm} cm
                  </span>
                </div>

                <div className="grid grid-cols-3 py-1 border-b border-current/5">
                  <span className="font-medium">Chest</span>
                  <span className="text-center font-mono text-[#777777]">
                    {baselineMeasurement?.chestCm ?? '-'} cm
                  </span>
                  <span className="text-right font-mono font-bold">
                    {latestMeasurement.chestCm} cm
                  </span>
                </div>

                <div className="grid grid-cols-3 py-1 border-b border-current/5">
                  <span className="font-medium">Arms (Flexed)</span>
                  <span className="text-center font-mono text-[#777777]">
                    {baselineMeasurement?.armsCm ?? '-'} cm
                  </span>
                  <span className="text-right font-mono font-bold">
                    {latestMeasurement.armsCm} cm
                  </span>
                </div>

                <div className="grid grid-cols-3 py-1">
                  <span className="font-medium">Hips</span>
                  <span className="text-center font-mono text-[#777777]">
                    {baselineMeasurement?.hipsCm ?? '-'} cm
                  </span>
                  <span className="text-right font-mono font-bold">
                    {latestMeasurement.hipsCm} cm
                  </span>
                </div>
              </div>
            ) : (
              <p className="text-xs text-[#777777] italic py-2">
                No measurements logged yet.
              </p>
            )}
          </div>
        </section>
      )}

      {/* Tab Content: COACHING NOTES */}
      {activeTab === 'notes' && (
        <section className="px-5 pt-4 space-y-4">
          <div className="flex items-center justify-between">
            <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
              Coaching Observations & Cues
            </h3>
            <button
              onClick={() => setIsEditingNotes(!isEditingNotes)}
              className="text-xs font-semibold underline flex items-center gap-1"
            >
              <Plus className="w-3 h-3" />
              <span>Add Note</span>
            </button>
          </div>

          {/* Add Note Form */}
          {isEditingNotes && (
            <form
              onSubmit={handleAddNote}
              className={`p-3.5 rounded-xl border space-y-2.5 ${
                isDark ? 'bg-[#141414] border-[#2A2A2A]' : 'bg-[#F7F7F5] border-[#D8D8D5]'
              }`}
            >
              <label className="text-[11px] font-semibold text-[#777777] uppercase tracking-wider">
                New Observation or Biomechanical Cue
              </label>
              <textarea
                value={newNoteText}
                onChange={(e) => setNewNoteText(e.target.value)}
                placeholder="e.g. Switched to neutral grip DB press due to AC joint tightness. Responded well."
                rows={3}
                className={`w-full p-2.5 text-xs rounded-lg border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#333333] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
                }`}
              />
              <div className="flex items-center justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setIsEditingNotes(false)}
                  className="px-3 py-1.5 text-xs font-medium text-[#777777]"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-3.5 py-1.5 text-xs font-bold bg-black text-white dark:bg-white dark:text-black rounded-lg"
                >
                  Save Note
                </button>
              </div>
            </form>
          )}

          {/* Existing Notes Display */}
          <div
            className={`p-4 rounded-xl border whitespace-pre-line text-xs leading-relaxed ${
              isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-white border-[#E8E8E5]'
            }`}
          >
            {client.coachingNotes ? (
              client.coachingNotes
            ) : (
              <span className="text-[#777777] italic">No coaching notes recorded yet.</span>
            )}
          </div>
        </section>
      )}
    </div>
  );
};
