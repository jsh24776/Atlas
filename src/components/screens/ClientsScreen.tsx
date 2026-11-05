import React, { useState, useMemo } from 'react';
import { 
  Search, 
  Plus, 
  ChevronRight, 
  UserCheck, 
  Clock, 
  Calendar,
  Filter
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { ClientStatus } from '../../types/atlas';

export const ClientsScreen: React.FC = () => {
  const { 
    clients, 
    sessions, 
    theme, 
    setSelectedClientId, 
    openCreateClient 
  } = useAtlas();

  const isDark = theme === 'dark';
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | ClientStatus>('all');

  // Filter clients
  const filteredClients = useMemo(() => {
    return clients.filter((client) => {
      const matchesSearch = 
        client.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        client.goal.toLowerCase().includes(searchQuery.toLowerCase()) ||
        client.email.toLowerCase().includes(searchQuery.toLowerCase());

      const matchesStatus = statusFilter === 'all' || client.status === statusFilter;
      return matchesSearch && matchesStatus;
    });
  }, [clients, searchQuery, statusFilter]);

  const activeCount = clients.filter(c => c.status === 'active').length;
  const onHoldCount = clients.filter(c => c.status === 'on_hold').length;
  const archivedCount = clients.filter(c => c.status === 'archived').length;

  return (
    <div className="flex flex-col pb-24">
      {/* Top Header */}
      <section className="px-5 pt-4 pb-2">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-xl font-bold tracking-tight">Clients</h1>
            <p className="text-xs text-[#777777]">
              {clients.length} Total Athletes & Clients · {activeCount} Active
            </p>
          </div>

          <button
            onClick={openCreateClient}
            className={`min-h-[40px] px-3 rounded-lg text-xs font-bold uppercase tracking-wider flex items-center gap-1.5 transition-transform active:scale-95 ${
              isDark
                ? 'bg-white text-black hover:bg-[#EFEFED]'
                : 'bg-black text-white hover:bg-[#222222]'
            }`}
          >
            <Plus className="w-3.5 h-3.5 stroke-[2.5]" />
            <span>Add Client</span>
          </button>
        </div>
      </section>

      {/* Search Bar */}
      <section className="px-5 py-2">
        <div
          className={`flex items-center gap-2.5 px-3 py-2 rounded-xl border transition-colors ${
            isDark
              ? 'bg-[#141414] border-[#222222] text-white focus-within:border-white/40'
              : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#0A0A0A] focus-within:border-black/40'
          }`}
        >
          <Search className="w-4 h-4 text-[#777777] shrink-0" />
          <input
            type="text"
            placeholder="Search by client name, goal, email..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full bg-transparent text-xs focus:outline-none placeholder:text-[#777777]"
          />
          {searchQuery && (
            <button
              onClick={() => setSearchQuery('')}
              className="text-[11px] font-mono text-[#777777] hover:text-white"
            >
              Clear
            </button>
          )}
        </div>
      </section>

      {/* Segmented Filter Controls */}
      <section className="px-5 py-1">
        <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar">
          <button
            onClick={() => setStatusFilter('all')}
            className={`px-3 py-1 rounded-md text-xs font-semibold whitespace-nowrap transition-colors ${
              statusFilter === 'all'
                ? isDark
                  ? 'bg-white text-black'
                  : 'bg-black text-white'
                : isDark
                  ? 'text-[#777777] hover:text-white'
                  : 'text-[#666666] hover:text-black'
            }`}
          >
            All ({clients.length})
          </button>

          <button
            onClick={() => setStatusFilter('active')}
            className={`px-3 py-1 rounded-md text-xs font-semibold whitespace-nowrap transition-colors ${
              statusFilter === 'active'
                ? isDark
                  ? 'bg-white text-black'
                  : 'bg-black text-white'
                : isDark
                  ? 'text-[#777777] hover:text-white'
                  : 'text-[#666666] hover:text-black'
            }`}
          >
            Active ({activeCount})
          </button>

          <button
            onClick={() => setStatusFilter('on_hold')}
            className={`px-3 py-1 rounded-md text-xs font-semibold whitespace-nowrap transition-colors ${
              statusFilter === 'on_hold'
                ? isDark
                  ? 'bg-white text-black'
                  : 'bg-black text-white'
                : isDark
                  ? 'text-[#777777] hover:text-white'
                  : 'text-[#666666] hover:text-black'
            }`}
          >
            On Hold ({onHoldCount})
          </button>

          <button
            onClick={() => setStatusFilter('archived')}
            className={`px-3 py-1 rounded-md text-xs font-semibold whitespace-nowrap transition-colors ${
              statusFilter === 'archived'
                ? isDark
                  ? 'bg-white text-black'
                  : 'bg-black text-white'
                : isDark
                  ? 'text-[#777777] hover:text-white'
                  : 'text-[#666666] hover:text-black'
            }`}
          >
            Archived ({archivedCount})
          </button>
        </div>
      </section>

      {/* Client List */}
      <section className="px-5 pt-3">
        {filteredClients.length === 0 ? (
          <div
            className={`p-8 rounded-2xl border text-center my-4 ${
              isDark
                ? 'bg-[#111111] border-[#1F1F1F]'
                : 'bg-[#F7F7F5] border-[#E3E3E0]'
            }`}
          >
            <UserCheck className="w-8 h-8 text-[#777777] mx-auto mb-2 opacity-50" />
            <h3 className="text-sm font-bold">No clients found</h3>
            <p className="text-xs text-[#777777] mt-1 max-w-[200px] mx-auto">
              No matching records for "{searchQuery}".
            </p>
            <button
              onClick={() => { setSearchQuery(''); setStatusFilter('all'); }}
              className="mt-3 text-xs font-semibold underline"
            >
              Reset Filters
            </button>
          </div>
        ) : (
          <div className="space-y-2">
            {filteredClients.map((client) => {
              // Find next session or last session for this client
              const clientSessions = sessions.filter(s => s.clientId === client.id);
              const upcomingSession = clientSessions.find(s => s.status === 'upcoming' || s.status === 'in_progress');
              const lastCompleted = clientSessions.filter(s => s.status === 'completed').pop();

              return (
                <div
                  key={client.id}
                  onClick={() => setSelectedClientId(client.id)}
                  className={`group flex items-center justify-between p-3.5 rounded-xl border transition-all cursor-pointer active:scale-[0.99] ${
                    isDark
                      ? 'bg-[#111111] hover:bg-[#161616] border-[#1E1E1E]'
                      : 'bg-white hover:bg-[#F9F9F8] border-[#E8E8E5]'
                  }`}
                >
                  <div className="flex items-center gap-3 min-w-0">
                    {/* Initials Avatar */}
                    <div
                      className={`w-11 h-11 rounded-full flex items-center justify-center font-bold text-xs shrink-0 border ${
                        isDark
                          ? 'bg-[#1C1C1C] border-[#2A2A2A] text-white'
                          : 'bg-[#EFEFED] border-[#D8D8D5] text-black'
                      }`}
                    >
                      {client.name
                        .split(' ')
                        .map(n => n[0])
                        .join('')
                        .slice(0, 2)}
                    </div>

                    <div className="min-w-0">
                      <div className="flex items-center gap-2">
                        <h3 className="text-sm font-bold tracking-tight truncate">
                          {client.name}
                        </h3>
                        <span
                          className={`text-[9px] font-mono uppercase tracking-wider px-1.5 py-0.5 rounded font-semibold ${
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

                      <p className="text-xs text-[#777777] truncate mt-0.5">
                        {client.goal}
                      </p>

                      <div className="flex items-center gap-2 text-[11px] text-[#999999] mt-1 font-mono">
                        {upcomingSession ? (
                          <span className="flex items-center gap-1 text-white dark:text-[#CCCCCC]">
                            <Clock className="w-3 h-3" />
                            Next: {upcomingSession.date.slice(5)} @ {upcomingSession.startTime}
                          </span>
                        ) : lastCompleted ? (
                          <span className="flex items-center gap-1">
                            <Calendar className="w-3 h-3" />
                            Last: {lastCompleted.date.slice(5)}
                          </span>
                        ) : (
                          <span>Joined {client.joinDate.slice(0, 7)}</span>
                        )}
                        <span>·</span>
                        <span>{client.stats.attendanceRatePct}% rate</span>
                      </div>
                    </div>
                  </div>

                  <ChevronRight className="w-4 h-4 text-[#777777] shrink-0 transition-transform group-hover:translate-x-0.5" />
                </div>
              );
            })}
          </div>
        )}
      </section>
    </div>
  );
};
