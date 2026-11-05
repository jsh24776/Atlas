import React, { useState } from 'react';
import { useAtlas } from '../../context/AtlasContext';
import type { AdminTab } from '../../context/AtlasContext';
import { 
  ArrowLeft,
  Users, 
  Dumbbell, 
  CreditCard, 
  TrendingUp, 
  ShieldCheck, 
  LogOut, 
  Package, 
  CheckCircle2, 
  Clock, 
  Calendar,
  AlertCircle,
  Plus
} from 'lucide-react';
import {
  MonthlyPlanScreen,
  SubscriptionOverviewScreen,
  SubscriptionPaymentPortalScreen,
  SubscriptionPaymentStatusScreen,
} from './SubscriptionScreens';
import type { SubscriptionPaymentRecord } from '../../types/registration';

type BillingView = 'overview' | 'plan' | 'payment' | 'status';

interface AdminDashboardScreenProps {
  billingOnly?: boolean;
  onExitRestrictedBilling?: () => void;
}

export const AdminDashboardScreen: React.FC<AdminDashboardScreenProps> = ({
  billingOnly = false,
  onExitRestrictedBilling,
}) => {
  const {
    theme,
    adminTab,
    setAdminTab,
    logout,
    clients,
    showToast,
    currentGymId,
    registeredGyms,
  } = useAtlas();
  const isDark = theme === 'dark';
  const [billingView, setBillingView] = useState<BillingView>('overview');
  const [latestPayment, setLatestPayment] = useState<SubscriptionPaymentRecord>();
  const currentGym = registeredGyms.find((gym) => gym.gymId === currentGymId);

  const [approvedCommissions, setApprovedCommissions] = useState<Record<string, boolean>>({
    comm_1: true,
    comm_2: true,
    comm_3: false,
  });

  const coachesList = [
    { id: 'coach_alex', name: 'Alexander Vance', role: 'Head Coach', specialty: 'Strength & Biomechanics', clients: 8, earned: 1840, pending: 280, active: true },
    { id: 'coach_elena', name: 'Elena Rostova', role: 'Senior Coach', specialty: 'Olympic Weightlifting', clients: 5, earned: 1120, pending: 190, active: true },
    { id: 'coach_marcus', name: 'Marcus Hayes', role: 'Athletic Coach', specialty: 'Powerlifting Prep', clients: 4, earned: 960, pending: 140, active: true },
    { id: 'coach_maya', name: 'Maya Lin', role: 'Former Coach', specialty: 'HYROX Conditioning', clients: 0, earned: 640, pending: 0, active: false },
  ];

  const packagesList = [
    { id: 'pkg_5', title: '5-Session Starter Pack', sessions: 5, price: 450, active: true, sold: 6 },
    { id: 'pkg_10', title: '10-Session Core Pack', sessions: 10, price: 800, active: true, sold: 12 },
    { id: 'pkg_15', title: '15-Session Pro Pack', sessions: 15, price: 1125, active: true, sold: 4 },
    { id: 'pkg_20', title: '20-Session Elite Pack', sessions: 20, price: 1400, active: true, sold: 3 },
  ];

  const recentTransactions = [
    { id: 'pay_1', client: 'Marcus Vance', package: '10-Session Core Pack', amount: 800, status: 'Paid', date: '2 days ago' },
    { id: 'pay_2', client: 'Elena Rostova', package: '5-Session Starter Pack', amount: 450, status: 'Paid', date: '3 days ago' },
    { id: 'pay_3', client: 'David Chen', package: '10-Session Core Pack', amount: 800, status: 'Pending', date: '5 days ago' },
    { id: 'pay_4', client: 'Liam O’Connor', package: '15-Session Pro Pack', amount: 1125, status: 'Paid', date: '1 week ago' },
  ];

  const commissionsList = [
    { id: 'comm_1', coach: 'Alexander Vance', athlete: 'Marcus Vance', session: 'Bench Peak & Triceps', amount: 32, status: approvedCommissions['comm_1'] ? 'Approved' : 'Pending' },
    { id: 'comm_2', coach: 'Alexander Vance', athlete: 'Elena Rostova', session: 'Overhead Press Strict', amount: 28, status: approvedCommissions['comm_2'] ? 'Approved' : 'Pending' },
    { id: 'comm_3', coach: 'Elena Rostova', athlete: 'David Chen', session: 'Squat Volume 4x8', amount: 36, status: approvedCommissions['comm_3'] ? 'Approved' : 'Pending' },
  ];

  const toggleApproveCommission = (id: string) => {
    setApprovedCommissions(prev => {
      const nextState = !prev[id];
      showToast(nextState ? 'Commission approved for payment' : 'Commission marked pending');
      return { ...prev, [id]: nextState };
    });
  };

  const navItems: { id: AdminTab; label: string; icon: React.FC<{ className?: string }> }[] = [
    { id: 'overview', label: 'Overview', icon: TrendingUp },
    { id: 'coaches', label: 'Coaches', icon: Users },
    { id: 'clients', label: 'Clients', icon: Dumbbell },
    { id: 'packages', label: 'Packages', icon: Package },
    { id: 'finance', label: 'Finance', icon: CreditCard },
    { id: 'billing', label: 'Billing', icon: ShieldCheck },
  ];
  const visibleNavItems = billingOnly
    ? navItems.filter((item) => item.id === 'billing')
    : navItems;

  return (
    <div className={`min-h-full flex flex-col ${isDark ? 'bg-[#0A0A0A] text-white' : 'bg-[#FFFFFF] text-[#0A0A0A]'}`}>
      {/* Admin Top Header */}
      <header className={`px-5 pt-4 pb-3 border-b shrink-0 flex items-center justify-between ${
        isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-[#F9F9FB] border-[#E8E8E5]'
      }`}>
        <div>
          <div className="flex items-center gap-1.5">
            <span className="text-[10px] font-mono tracking-widest font-black uppercase text-[#8E8E93]">
              ATLAS GYM COMMAND
            </span>
            <span className="w-1.5 h-1.5 rounded-full bg-[#30D158]" />
          </div>
          <h2 className="text-lg font-black tracking-tight">
            Administrator Dashboard
          </h2>
        </div>

        <div className="flex items-center gap-2">
          {/* Sign Out Button */}
          <button
            onClick={logout}
            className={`p-1.5 rounded-lg border text-red-500 transition-all hover:bg-red-500/10 active:scale-95 ${
              isDark ? 'border-[#2C2C2E]' : 'border-[#E5E5EA]'
            }`}
            title="Sign Out of Atlas"
          >
            <LogOut className="w-4 h-4" />
          </button>
        </div>
      </header>

      {billingOnly && (
        <button
          type="button"
          onClick={onExitRestrictedBilling}
          className="flex shrink-0 items-center gap-1 border-b border-current/10 px-4 py-3 text-xs font-semibold text-[#8E8E93]"
        >
          <ArrowLeft className="h-4 w-4" />
          Back to subscription notice
        </button>
      )}

      {/* Admin Navigation Segmented Strip */}
      <div className={`px-4 py-2 border-b shrink-0 overflow-x-auto no-scrollbar flex items-center gap-1.5 ${
        isDark ? 'bg-[#0A0A0A] border-[#1C1C1E]' : 'bg-white border-[#EFEFED]'
      }`}>
        {visibleNavItems.map((item) => {
          const isActive = adminTab === item.id;
          const Icon = item.icon;
          return (
            <button
              key={item.id}
              onClick={() => {
                setBillingView('overview');
                setAdminTab(item.id);
              }}
              className={`flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-semibold whitespace-nowrap transition-all ${
                isActive
                  ? (isDark ? 'bg-white text-black' : 'bg-black text-white shadow-sm')
                  : (isDark ? 'text-[#8E8E93] hover:text-white' : 'text-[#8E8E93] hover:text-black')
              }`}
            >
              <Icon className="w-3.5 h-3.5" />
              <span>{item.label}</span>
            </button>
          );
        })}
      </div>

      {/* Scrollable Content Body */}
      <div className="flex-1 overflow-y-auto px-5 py-4 space-y-4 pb-20">
        {adminTab === 'billing' && currentGym && (
          billingView === 'plan' ? (
            <MonthlyPlanScreen
              gym={currentGym}
              onBack={() => setBillingView('overview')}
              onSubscribeNow={() => setBillingView('payment')}
            />
          ) : billingView === 'payment' ? (
            <SubscriptionPaymentPortalScreen
              gym={currentGym}
              onBack={() => setBillingView('plan')}
              onSubmitted={(payment) => {
                setLatestPayment(payment);
                setBillingView('status');
              }}
            />
          ) : billingView === 'status' && latestPayment ? (
            <SubscriptionPaymentStatusScreen
              gym={currentGym}
              payment={latestPayment}
              onReturn={() => setBillingView('overview')}
              onRetry={() => setBillingView('payment')}
              onContinueToDashboard={() => {
                setBillingView('overview');
                setAdminTab('overview');
              }}
            />
          ) : (
            <SubscriptionOverviewScreen
              gym={currentGym}
              onSubscribeNow={() => setBillingView('plan')}
            />
          )
        )}

        {adminTab === 'billing' && !currentGym && (
          <p role="alert" className="rounded-xl border border-current/10 p-4 text-xs text-[#8E8E93]">
            No gym is associated with this administrator account.
          </p>
        )}

        {/* VIEW 1: OVERVIEW */}
        {adminTab === 'overview' && (
          <div className="space-y-4">
            {/* Top Revenue Stat Card */}
            <div className={`p-4 rounded-2xl border ${
              isDark ? 'bg-[#141416] border-[#242426]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}>
              <div className="flex items-center justify-between">
                <span className="text-[11px] font-bold uppercase tracking-wider text-[#8E8E93]">
                  Total Recorded Revenue
                </span>
                <span className="text-[10px] font-mono px-2 py-0.5 rounded-full bg-[#30D158]/15 text-[#30D158] font-bold">
                  +18.4% MoM
                </span>
              </div>
              <div className="text-3xl font-black font-mono tracking-tight mt-1">
                ₱4,175.00
              </div>
              <div className="grid grid-cols-2 gap-2 mt-3 pt-3 border-t border-current/10 text-xs">
                <div>
                  <span className="text-[10px] text-[#8E8E93] block">Gym Revenue Share</span>
                  <span className="font-bold font-mono">₱2,835.00</span>
                </div>
                <div>
                  <span className="text-[10px] text-[#8E8E93] block">Coach Commissions</span>
                  <span className="font-bold font-mono text-[#30D158]">₱1,340.00</span>
                </div>
              </div>
            </div>

            {/* Quick KPI Grid */}
            <div className="grid grid-cols-3 gap-2">
              <div className={`p-3 rounded-xl border text-center ${
                isDark ? 'bg-[#141416] border-[#242426]' : 'bg-white border-[#E5E5EA]'
              }`}>
                <span className="text-[10px] uppercase font-bold text-[#8E8E93] block">Coaches</span>
                <span className="text-lg font-black font-mono">3 / 4</span>
                <span className="text-[9px] text-[#30D158] block mt-0.5">3 Active</span>
              </div>
              <div className={`p-3 rounded-xl border text-center ${
                isDark ? 'bg-[#141416] border-[#242426]' : 'bg-white border-[#E5E5EA]'
              }`}>
                <span className="text-[10px] uppercase font-bold text-[#8E8E93] block">Athletes</span>
                <span className="text-lg font-black font-mono">{clients.length}</span>
                <span className="text-[9px] text-[#8E8E93] block mt-0.5">All Rostered</span>
              </div>
              <div className={`p-3 rounded-xl border text-center ${
                isDark ? 'bg-[#141416] border-[#242426]' : 'bg-white border-[#E5E5EA]'
              }`}>
                <span className="text-[10px] uppercase font-bold text-[#8E8E93] block">Remaining</span>
                <span className="text-lg font-black font-mono">38</span>
                <span className="text-[9px] text-[#8E8E93] block mt-0.5">Sessions</span>
              </div>
            </div>

            {/* Coaches Performance Strip */}
            <div>
              <div className="flex items-center justify-between mb-2">
                <h3 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
                  Active Coaching Roster
                </h3>
                <button
                  onClick={() => setAdminTab('coaches')}
                  className="text-xs text-[#8E8E93] hover:text-current font-medium"
                >
                  View All &rarr;
                </button>
              </div>
              <div className={`rounded-xl border divide-y overflow-hidden ${
                isDark ? 'bg-[#141416] border-[#242426] divide-[#242426]' : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
              }`}>
                {coachesList.slice(0, 3).map(coach => (
                  <div key={coach.id} className="p-3 flex items-center justify-between">
                    <div>
                      <div className="text-xs font-bold">{coach.name}</div>
                      <div className="text-[10px] text-[#8E8E93]">{coach.specialty} · {coach.clients} athletes</div>
                    </div>
                    <div className="text-right font-mono">
                      <div className="text-xs font-bold text-[#30D158]">₱{coach.earned}</div>
                      <div className="text-[10px] text-[#8E8E93]">₱{coach.pending} pend.</div>
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* Quick Action Buttons */}
            <div className="grid grid-cols-2 gap-2 pt-1">
              <button
                onClick={() => setAdminTab('packages')}
                className={`py-2.5 px-3 rounded-xl border text-xs font-semibold flex items-center justify-center gap-1.5 ${
                  isDark ? 'bg-[#141416] border-[#242426] hover:bg-neutral-800' : 'bg-white border-[#E5E5EA] hover:bg-neutral-50 shadow-sm'
                }`}
              >
                <Package className="w-3.5 h-3.5" />
                <span>Session Packages</span>
              </button>
              <button
                onClick={() => setAdminTab('finance')}
                className={`py-2.5 px-3 rounded-xl border text-xs font-semibold flex items-center justify-center gap-1.5 ${
                  isDark ? 'bg-[#141416] border-[#242426] hover:bg-neutral-800' : 'bg-white border-[#E5E5EA] hover:bg-neutral-50 shadow-sm'
                }`}
              >
                <CreditCard className="w-3.5 h-3.5" />
                <span>Pending Payouts</span>
              </button>
            </div>
          </div>
        )}

        {/* VIEW 2: COACHES */}
        {adminTab === 'coaches' && (
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <h3 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
                Coaching Staff ({coachesList.length})
              </h3>
              <button
                onClick={() => showToast('Coach invitation modal simulated')}
                className={`px-2.5 py-1 rounded-lg text-xs font-bold flex items-center gap-1 ${
                  isDark ? 'bg-white text-black' : 'bg-black text-white'
                }`}
              >
                <Plus className="w-3 h-3" />
                <span>Add Coach</span>
              </button>
            </div>
            <div className={`rounded-xl border divide-y overflow-hidden ${
              isDark ? 'bg-[#141416] border-[#242426] divide-[#242426]' : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
            }`}>
              {coachesList.map(c => (
                <div key={c.id} className="p-3.5 space-y-2">
                  <div className="flex items-center justify-between">
                    <div>
                      <div className="flex items-center gap-2">
                        <span className="text-xs font-bold">{c.name}</span>
                        <span className={`text-[9px] px-1.5 py-0.2 rounded font-mono ${
                          c.active ? 'bg-[#30D158]/20 text-[#30D158]' : 'bg-neutral-500/20 text-[#8E8E93]'
                        }`}>
                          {c.active ? 'ACTIVE' : 'ARCHIVED'}
                        </span>
                      </div>
                      <p className="text-[11px] text-[#8E8E93] mt-0.5">{c.specialty}</p>
                    </div>
                    <div className="text-right font-mono">
                      <div className="text-xs font-bold text-[#30D158]">₱{c.earned} earned</div>
                      <div className="text-[10px] text-[#8E8E93]">{c.clients} athletes assigned</div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* VIEW 3: CLIENTS */}
        {adminTab === 'clients' && (
          <div className="space-y-3">
            <h3 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
              Gym Athletes Roster ({clients.length})
            </h3>
            <div className={`rounded-xl border divide-y overflow-hidden ${
              isDark ? 'bg-[#141416] border-[#242426] divide-[#242426]' : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
            }`}>
              {clients.map(c => {
                const totalPackage = 10;
                const remaining = Math.max(0, totalPackage - (c.stats.totalSessions % totalPackage || 4));
                return (
                  <div key={c.id} className="p-3 flex items-center justify-between">
                    <div>
                      <div className="text-xs font-bold">{c.name}</div>
                      <div className="text-[10px] text-[#8E8E93]">{c.goal} · Assigned: Alexander Vance</div>
                    </div>
                    <div className="text-right font-mono">
                      <span className={`text-[10px] font-bold px-2 py-0.5 rounded-full ${
                        remaining <= 2
                          ? 'bg-amber-500/20 text-amber-500'
                          : 'bg-current/10 text-current'
                      }`}>
                        {remaining} left
                      </span>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
        )}

        {/* VIEW 4: PACKAGES */}
        {adminTab === 'packages' && (
          <div className="space-y-3">
            <h3 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
              Active Session Packages
            </h3>
            <div className={`rounded-xl border divide-y overflow-hidden ${
              isDark ? 'bg-[#141416] border-[#242426] divide-[#242426]' : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
            }`}>
              {packagesList.map(pkg => (
                <div key={pkg.id} className="p-3.5 flex items-center justify-between">
                  <div>
                    <div className="text-xs font-bold">{pkg.title}</div>
                    <div className="text-[10px] text-[#8E8E93]">{pkg.sessions} training sessions · {pkg.sold} purchased</div>
                  </div>
                  <div className="text-right font-mono">
                    <div className="text-xs font-bold">₱{pkg.price}</div>
                    <div className="text-[10px] text-[#8E8E93]">₱{(pkg.price / pkg.sessions).toFixed(0)}/session</div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* VIEW 5: FINANCE & COMMISSIONS */}
        {adminTab === 'finance' && (
          <div className="space-y-4">
            <div>
              <h3 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93] mb-2">
                Pending Coach Commissions
              </h3>
              <div className={`rounded-xl border divide-y overflow-hidden ${
                isDark ? 'bg-[#141416] border-[#242426] divide-[#242426]' : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
              }`}>
                {commissionsList.map(comm => (
                  <div key={comm.id} className="p-3 flex items-center justify-between">
                    <div>
                      <div className="text-xs font-bold">{comm.coach}</div>
                      <div className="text-[10px] text-[#8E8E93]">{comm.athlete} · {comm.session}</div>
                    </div>
                    <div className="flex items-center gap-2 font-mono">
                      <span className="text-xs font-bold text-[#30D158]">₱{comm.amount}</span>
                      <button
                        onClick={() => toggleApproveCommission(comm.id)}
                        className={`px-2 py-1 rounded text-[10px] font-bold tracking-tight transition-all active:scale-95 ${
                          comm.status === 'Approved'
                            ? 'bg-[#30D158] text-white'
                            : (isDark ? 'bg-white/10 text-white' : 'bg-black/10 text-black')
                        }`}
                      >
                        {comm.status === 'Approved' ? 'Approved' : 'Approve'}
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </div>

            <div>
              <h3 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93] mb-2">
                Recent Gym Payments
              </h3>
              <div className={`rounded-xl border divide-y overflow-hidden ${
                isDark ? 'bg-[#141416] border-[#242426] divide-[#242426]' : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
              }`}>
                {recentTransactions.map(tx => (
                  <div key={tx.id} className="p-3 flex items-center justify-between">
                    <div>
                      <div className="text-xs font-bold">{tx.client}</div>
                      <div className="text-[10px] text-[#8E8E93]">{tx.package} · {tx.date}</div>
                    </div>
                    <div className="text-right font-mono">
                      <div className="text-xs font-bold">₱{tx.amount}</div>
                      <span className={`text-[9px] font-bold ${
                        tx.status === 'Paid' ? 'text-[#30D158]' : 'text-amber-500'
                      }`}>
                        {tx.status}
                      </span>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
