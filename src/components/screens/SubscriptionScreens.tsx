import React, { useEffect, useState } from 'react';
import { ArrowLeft, CheckCircle2, Clock3, LogOut, Upload } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { effectiveSubscriptionStatus } from '../../data/mockRegistration';
import { atlasMonthlyPlan } from '../../data/subscriptionPlan';
import type {
  GymRecord,
  SubscriptionPaymentRecord,
  SubscriptionPaymentMethod,
  SubscriptionPaymentStatus,
  SubscriptionStatus,
} from '../../types/registration';

interface SubscriptionOverviewScreenProps {
  gym: GymRecord;
  onSubscribeNow: () => void;
}

interface MonthlyPlanScreenProps {
  gym: GymRecord;
  onBack: () => void;
  onSubscribeNow: () => void;
}

interface SubscriptionExpiredScreenProps {
  gym: GymRecord;
  role: 'admin' | 'coach';
  onRenew: () => void;
  onViewHistory: () => void;
  onLogout: () => void;
}

const statusLabel: Record<SubscriptionStatus, string> = {
  freeTrial: 'Free Trial',
  active: 'Active',
  paymentPending: 'Payment Pending',
  expired: 'Expired',
  cancelled: 'Cancelled',
};

const paymentStatusLabel: Record<SubscriptionStatus, string> = {
  freeTrial: 'Not Required Yet',
  active: 'Active',
  paymentPending: 'Pending',
  expired: 'No active payment',
  cancelled: 'No active payment',
};

const formatDate = (date: string): string =>
  new Date(date).toLocaleDateString(undefined, {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  });

const remainingLabel = (milliseconds: number): string => {
  if (milliseconds <= 0) return 'TRIAL ENDED';
  const days = Math.floor(milliseconds / 86_400_000);
  if (days > 0) return `${days} ${days === 1 ? 'DAY' : 'DAYS'} LEFT`;
  const hours = Math.floor(milliseconds / 3_600_000);
  if (hours > 0) return `${hours} ${hours === 1 ? 'HOUR' : 'HOURS'} LEFT`;
  const minutes = Math.max(1, Math.ceil(milliseconds / 60_000));
  return `${minutes} MINUTES LEFT`;
};

const useThemeClasses = () => {
  const { theme } = useAtlas();
  const isDark = theme === 'dark';
  return {
    isDark,
    card: isDark
      ? 'border-[#2C2C2E] bg-[#1C1C1E]'
      : 'border-[#E5E5EA] bg-white',
    raised: isDark
      ? 'border-[#2C2C2E] bg-[#141416]'
      : 'border-[#E5E5EA] bg-[#F2F2F7]',
    primaryButton: isDark
      ? 'bg-white text-black hover:bg-neutral-200'
      : 'bg-black text-white hover:bg-neutral-800',
  };
};

export const SubscriptionOverviewScreen: React.FC<
  SubscriptionOverviewScreenProps
> = ({ gym, onSubscribeNow }) => {
  const { isDark, card, raised, primaryButton } = useThemeClasses();
  const { subscriptionPayments } = useAtlas();
  const [now, setNow] = useState(() => Date.now());

  useEffect(() => {
    const interval = window.setInterval(() => setNow(Date.now()), 60_000);
    return () => window.clearInterval(interval);
  }, []);

  const status = effectiveSubscriptionStatus(gym, new Date(now));
  const isTrial = status === 'freeTrial' || status === 'paymentPending';
  const payments = subscriptionPayments
    .filter((payment) => payment.gymId === gym.gymId)
    .slice()
    .reverse();
  const latestPayment = payments[0];
  const start = Date.parse(gym.trialStartDate);
  const end = Date.parse(gym.trialEndDate);
  const duration = end - start;
  const progress = duration > 0
    ? Math.max(0, Math.min(1, (now - start) / duration))
    : 1;
  const remaining = Math.max(0, end - now);
  const currentPlan = status === 'active'
    ? atlasMonthlyPlan.name
    : isTrial
      ? 'Free Trial'
      : 'No active plan';
  const currentPaymentStatus = status === 'active'
    ? 'Active'
    : latestPayment
    ? {
        successful: 'Successful',
        pending: 'Pending',
        failed: 'Failed',
        cancelled: 'Cancelled',
      }[latestPayment.paymentStatus]
    : paymentStatusLabel[status];

  return (
    <div className="space-y-4">
      <div>
        <h1 className="text-lg font-black">Subscription &amp; Billing</h1>
        <p className="mt-1 text-xs text-[#8E8E93]">{gym.gymName}</p>
      </div>

      <section className={`rounded-2xl border p-4 ${card}`}>
        <div className="flex items-center justify-between gap-3">
          <h2 className="text-sm font-bold">{statusLabel[status]}</h2>
          <span className={`rounded-full border px-2.5 py-1 text-[10px] font-bold ${
            isDark
              ? 'border-[#444] bg-white/5 text-white'
              : 'border-[#D1D1D6] bg-black/5 text-black'
          }`}>
            {statusLabel[status]}
          </span>
        </div>

        <dl className="mt-4 space-y-3 text-xs">
          <DetailRow label="Current plan" value={currentPlan} />
          <DetailRow label="Monthly price" value={atlasMonthlyPlan.priceLabel} />
          <DetailRow label="Payment status" value={currentPaymentStatus} />
          {status === 'active' && gym.subscriptionStartDate && (
            <DetailRow
              label="Subscription started"
              value={formatDate(gym.subscriptionStartDate)}
            />
          )}
          {status === 'active' && gym.nextBillingDate && (
            <DetailRow
              label="Next billing date"
              value={formatDate(gym.nextBillingDate)}
            />
          )}
        </dl>

        {isTrial && (
          <div className="mt-5 border-t border-current/10 pt-4">
            <p className="text-lg font-black tracking-tight">{remainingLabel(remaining)}</p>
            <div
              className="mt-2 h-1.5 overflow-hidden rounded-full bg-current/10"
              role="progressbar"
              aria-label="Trial elapsed"
              aria-valuenow={Math.round(progress * 100)}
              aria-valuemin={0}
              aria-valuemax={100}
            >
              <div
                className="h-full bg-current transition-[width] duration-300"
                style={{ width: `${progress * 100}%` }}
              />
            </div>
            <dl className="mt-3 space-y-2 text-xs">
              <DetailRow label="Trial started" value={formatDate(gym.trialStartDate)} />
              <DetailRow label="Trial expires" value={formatDate(gym.trialEndDate)} />
            </dl>
          </div>
        )}

      </section>

      {payments.length > 0 && (
        <section className={`rounded-2xl border p-4 ${card}`}>
          <h2 className="text-sm font-bold">Payment history</h2>
          <div className="mt-3 divide-y divide-current/10">
            {payments.slice(0, 10).map((payment) => (
              <PaymentHistoryItem key={payment.transactionId} payment={payment} />
            ))}
          </div>
        </section>
      )}

      <section className={`rounded-2xl border p-4 ${raised}`}>
        <p className="text-[10px] font-bold uppercase tracking-widest text-[#8E8E93]">
          Next available plan
        </p>
        <div className="mt-2 flex items-center justify-between gap-3">
          <h2 className="text-sm font-bold">{atlasMonthlyPlan.name}</h2>
          <span className="shrink-0 text-xs font-bold">{atlasMonthlyPlan.priceLabel}</span>
        </div>
        <button
          type="button"
          onClick={onSubscribeNow}
          className={`mt-4 w-full rounded-full px-4 py-3 text-xs font-black uppercase tracking-wider ${primaryButton}`}
        >
          {status === 'expired' || status === 'cancelled'
            ? 'Renew Subscription'
            : status === 'active'
              ? 'Renew Subscription'
              : 'Subscribe Now'}
        </button>
      </section>
    </div>
  );
};

export const MonthlyPlanScreen: React.FC<MonthlyPlanScreenProps> = ({
  gym,
  onBack,
  onSubscribeNow,
}) => {
  const { isDark, card, primaryButton } = useThemeClasses();
  const status = effectiveSubscriptionStatus(gym);
  const paidSubscription = Boolean(gym.subscriptionStartDate);
  const periodEnd = paidSubscription
    ? gym.expirationDate ?? gym.nextBillingDate ?? gym.trialEndDate
    : gym.trialEndDate;

  return (
    <div className="space-y-4">
      <button
        type="button"
        onClick={onBack}
        className="inline-flex items-center gap-1 text-xs font-semibold text-[#8E8E93]"
      >
        <ArrowLeft className="h-4 w-4" />
        Subscription overview
      </button>

      <div>
        <h1 className="text-lg font-black">{atlasMonthlyPlan.name}</h1>
        <p className="mt-1 text-xs text-[#8E8E93]">
          One plan covers your gym and its authorized users.
        </p>
      </div>

      <section className={`rounded-2xl border p-5 ${card}`}>
        <p className="text-2xl font-black tracking-tight">{atlasMonthlyPlan.priceLabel}</p>
        <p className="mt-1 text-xs text-[#8E8E93]">Billed monthly. No extra fees.</p>
        <div className="my-4 border-t border-current/10" />
        <h2 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
          Included features
        </h2>
        <ul className="mt-3 space-y-2.5">
          {atlasMonthlyPlan.features.map((feature) => (
            <li key={feature} className="flex items-start gap-2 text-xs">
              <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-[#8E8E93]" />
              <span>{feature}</span>
            </li>
          ))}
        </ul>
      </section>

      <section className={`rounded-2xl border p-4 ${
        isDark ? 'border-[#2C2C2E] bg-[#141416]' : 'border-[#E5E5EA] bg-[#F2F2F7]'
      }`}>
        <h2 className="text-xs font-bold">
          {status === 'active'
            ? 'Your current subscription'
            : paidSubscription
              ? 'Previous subscription'
              : 'Your current trial'}
        </h2>
        <dl className="mt-3 space-y-2 text-xs">
          <DetailRow label="Gym" value={gym.gymName} />
          <DetailRow
            label={
              status === 'active'
                ? 'Next billing date'
                : paidSubscription
                  ? 'Expired on'
                  : 'Trial expires'
            }
            value={formatDate(periodEnd)}
          />
        </dl>
      </section>

      <button
        type="button"
        onClick={onSubscribeNow}
        className={`w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider ${primaryButton}`}
      >
        {status === 'active' || status === 'expired' || status === 'cancelled'
          ? 'Renew Subscription'
          : 'Subscribe Now'}
      </button>
      <p className="text-center text-[10px] text-[#8E8E93]">
        Demo only. No payment is made on this screen.
      </p>
    </div>
  );
};

const paymentMethodLabel: Record<SubscriptionPaymentMethod, string> = {
  gcash: 'GCash',
  maya: 'Maya',
  bankTransfer: 'Bank Transfer',
};

const paymentOutcomeLabel: Record<SubscriptionPaymentStatus, string> = {
  successful: 'Successful',
  pending: 'Pending',
  failed: 'Failed',
  cancelled: 'Cancelled',
};

const PaymentHistoryItem: React.FC<{ payment: SubscriptionPaymentRecord }> = ({
  payment,
}) => (
  <div className="flex items-start justify-between gap-3 py-3 first:pt-0 last:pb-0">
    <div className="min-w-0">
      <p className="text-xs font-bold">
        {paymentMethodLabel[payment.paymentMethod]} · {paymentOutcomeLabel[payment.paymentStatus]}
      </p>
      <p className="mt-1 break-all text-[10px] text-[#8E8E93]">
        {formatDate(payment.createdAt)} · {payment.referenceNumber}
      </p>
    </div>
    <span className="shrink-0 text-xs font-bold">₱{payment.amount}</span>
  </div>
);

interface SubscriptionPaymentPortalScreenProps {
  gym: GymRecord;
  onBack: () => void;
  onSubmitted: (payment: SubscriptionPaymentRecord) => void;
}

export const SubscriptionPaymentPortalScreen: React.FC<
  SubscriptionPaymentPortalScreenProps
> = ({ gym, onBack, onSubmitted }) => {
  const { card, primaryButton } = useThemeClasses();
  const { submitSubscriptionPayment } = useAtlas();
  const [method, setMethod] = useState<SubscriptionPaymentMethod>('gcash');
  const [outcome, setOutcome] = useState<SubscriptionPaymentStatus>('successful');
  const [bankReference, setBankReference] = useState('');
  const [proofDataUrl, setProofDataUrl] = useState<string>();
  const [proofName, setProofName] = useState('');
  const [error, setError] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);

  const chooseProof = (file?: File) => {
    if (!file) return;
    if (file.size > 4 * 1024 * 1024) {
      setError('Choose a proof image smaller than 4 MB.');
      return;
    }
    if (!file.type.startsWith('image/')) {
      setError('Choose an image file for payment proof.');
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result !== 'string') {
        setError('Could not read the selected proof image.');
        return;
      }
      setProofDataUrl(reader.result);
      setProofName(file.name);
      setError('');
    };
    reader.onerror = () => setError('Could not read the selected proof image.');
    reader.readAsDataURL(file);
  };

  const submit = async () => {
    if (method === 'bankTransfer' && !bankReference.trim()) {
      setError('Enter the bank transfer reference number.');
      return;
    }
    setIsSubmitting(true);
    setError('');
    try {
      const payment = await submitSubscriptionPayment({
        gymId: gym.gymId,
        paymentMethod: method,
        outcome,
        bankReference: bankReference.trim() || undefined,
        proofDataUrl,
      });
      onSubmitted(payment);
    } catch (submitError) {
      setError(
        submitError instanceof Error
          ? submitError.message
          : 'Could not save this demo payment.',
      );
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="space-y-4">
      <button
        type="button"
        onClick={onBack}
        className="inline-flex items-center gap-1 text-xs font-semibold text-[#8E8E93]"
      >
        <ArrowLeft className="h-4 w-4" />
        Back to plan
      </button>
      <div>
        <h1 className="text-lg font-black">Demo Payment Portal</h1>
        <p className="mt-1 text-xs text-[#8E8E93]">
          Select how you want to simulate payment for {gym.gymName}.
        </p>
      </div>

      <section className={`rounded-2xl border p-4 ${card}`}>
        <p className="text-[10px] font-black uppercase tracking-wide text-[#8E8E93]">
          Demo only — no real money will be transferred.
        </p>
        <dl className="mt-3 space-y-2 text-xs">
          <DetailRow label="Plan" value={atlasMonthlyPlan.name} />
          <DetailRow label="Amount due" value={atlasMonthlyPlan.priceLabel} />
        </dl>
      </section>

      <section>
        <h2 className="mb-2 text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
          Payment method
        </h2>
        <div className="grid grid-cols-3 gap-2">
          {(['gcash', 'maya', 'bankTransfer'] as const).map((option) => (
            <button
              key={option}
              type="button"
              onClick={() => {
                setMethod(option);
                setError('');
              }}
              aria-pressed={method === option}
              className={`rounded-xl border px-2 py-3 text-xs font-bold ${
                method === option
                  ? 'border-current bg-current/10'
                  : 'border-current/10'
              }`}
            >
              {paymentMethodLabel[option]}
            </button>
          ))}
        </div>
      </section>

      <section className={`rounded-2xl border p-4 ${card}`}>
        {method === 'bankTransfer' ? (
          <div className="space-y-2 text-xs">
            <p className="font-black text-[#8E8E93]">FICTIONAL DEMO BANK DETAILS</p>
            <p>Bank: Atlas Demo Bank (not a real bank)</p>
            <p>Account name: Atlas Demo Account (fictional)</p>
            <p>Account number: 0000-0000-0000 (fictional)</p>
            <label className="block pt-2 font-semibold" htmlFor="bank-reference">
              Transfer reference number
            </label>
            <input
              id="bank-reference"
              value={bankReference}
              onChange={(event) => setBankReference(event.target.value)}
              className="w-full rounded-xl border border-current/15 bg-transparent px-3 py-2.5 text-sm"
              placeholder="Enter your transfer reference"
            />
            <label className="inline-flex cursor-pointer items-center gap-2 rounded-xl border border-current/15 px-3 py-2 text-xs font-semibold">
              <Upload className="h-4 w-4" />
              {proofName || 'Upload optional proof'}
              <input
                type="file"
                accept="image/*"
                className="sr-only"
                onChange={(event) => chooseProof(event.target.files?.[0])}
              />
            </label>
            {proofDataUrl && (
              <img
                src={proofDataUrl}
                alt="Selected payment proof preview"
                className="max-h-40 rounded-xl border border-current/10 object-contain"
              />
            )}
          </div>
        ) : (
          <div className="text-xs">
            <p className="font-bold">{paymentMethodLabel[method]} demo checkout</p>
            <p className="mt-1 text-[#8E8E93]">
              Continue to simulate a {paymentMethodLabel[method]} payment. No wallet app opens and no wallet credentials are collected.
            </p>
          </div>
        )}
      </section>

      <section className={`rounded-2xl border p-4 ${card}`}>
        <label
          htmlFor="demo-payment-outcome"
          className="block text-xs font-bold"
        >
          Demo result
        </label>
        <p className="mt-1 text-[11px] text-[#8E8E93]">
          Select the simulated result for this test transaction.
        </p>
        <select
          id="demo-payment-outcome"
          value={outcome}
          onChange={(event) =>
            setOutcome(event.target.value as SubscriptionPaymentStatus)
          }
          className="mt-3 w-full rounded-xl border border-current/15 bg-transparent px-3 py-2.5 text-xs"
        >
          {(['successful', 'pending', 'failed', 'cancelled'] as const).map(
            (value) => (
              <option key={value} value={value} className="text-black">
                {paymentOutcomeLabel[value]}
              </option>
            ),
          )}
        </select>
      </section>

      {error && (
        <p role="alert" className="rounded-xl border border-current/15 p-3 text-xs">
          {error}
        </p>
      )}
      <button
        type="button"
        onClick={submit}
        disabled={isSubmitting}
        className={`w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider disabled:opacity-50 ${primaryButton}`}
      >
        {isSubmitting
          ? 'Processing...'
          : method === 'bankTransfer'
            ? 'Confirm Bank Transfer'
            : 'Continue Payment'}
      </button>
      <p className="text-center text-[10px] text-[#8E8E93]">
        Never enter or share a PIN, OTP, or banking password in this demo.
      </p>
    </div>
  );
};

interface SubscriptionPaymentStatusScreenProps {
  gym: GymRecord;
  payment: SubscriptionPaymentRecord;
  onReturn: () => void;
  onRetry: () => void;
  onContinueToDashboard: () => void;
}

export const SubscriptionPaymentStatusScreen: React.FC<
  SubscriptionPaymentStatusScreenProps
> = ({ gym, payment, onReturn, onRetry, onContinueToDashboard }) => {
  const { card, primaryButton } = useThemeClasses();
  const message: Record<SubscriptionPaymentStatus, string> = {
    successful: 'Your demo subscription is active. No real money was transferred.',
    pending: 'This demo payment is awaiting confirmation. It has not activated a subscription.',
    failed: 'The simulated payment did not complete. No subscription was activated.',
    cancelled: 'The simulated payment was cancelled. No subscription was activated.',
  };

  const isSuccessful = payment.paymentStatus === 'successful';
  return (
    <div className="space-y-4 pt-3">
      <div className="text-center">
        {isSuccessful ? (
          <CheckCircle2 className="mx-auto h-11 w-11" />
        ) : (
          <Clock3 className="mx-auto h-11 w-11" />
        )}
        <h1 className="mt-3 text-lg font-black">
          Payment {paymentOutcomeLabel[payment.paymentStatus].toLowerCase()}
        </h1>
        <p className="mt-1 text-xs text-[#8E8E93]">
          {message[payment.paymentStatus]}
        </p>
      </div>

      <section className={`rounded-2xl border p-4 ${card}`}>
        <dl className="space-y-3 text-xs">
          <DetailRow label="Gym" value={gym.gymName} />
          <DetailRow label="Plan" value={atlasMonthlyPlan.name} />
          <DetailRow label="Amount" value={`₱${payment.amount} (demo)`} />
          <DetailRow label="Method" value={paymentMethodLabel[payment.paymentMethod]} />
          <DetailRow label="Status" value={paymentOutcomeLabel[payment.paymentStatus]} />
          <DetailRow label="Transaction reference" value={payment.referenceNumber} />
          {payment.bankReference && (
            <DetailRow label="Bank transfer reference" value={payment.bankReference} />
          )}
          <DetailRow label="Submitted" value={formatDate(payment.createdAt)} />
          {isSuccessful && gym.subscriptionStartDate && (
            <DetailRow label="Subscription starts" value={formatDate(gym.subscriptionStartDate)} />
          )}
          {isSuccessful && gym.nextBillingDate && (
            <DetailRow label="Next billing date" value={formatDate(gym.nextBillingDate)} />
          )}
        </dl>
      </section>

      {(payment.paymentStatus === 'failed' || payment.paymentStatus === 'cancelled') && (
        <button
          type="button"
          onClick={onRetry}
          className={`w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider ${primaryButton}`}
        >
          Try Again
        </button>
      )}
      {isSuccessful && (
        <button
          type="button"
          onClick={onContinueToDashboard}
          className={`w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider ${primaryButton}`}
        >
          Continue to Admin Dashboard
        </button>
      )}
      <button
        type="button"
        onClick={onReturn}
        className={`w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider ${primaryButton}`}
      >
        {isSuccessful ? 'View Subscription' : 'Return to Billing'}
      </button>
    </div>
  );
};

export const SubscriptionExpiredScreen: React.FC<
  SubscriptionExpiredScreenProps
> = ({ gym, role, onRenew, onViewHistory, onLogout }) => {
  const { card, primaryButton } = useThemeClasses();
  const expirationDate = gym.subscriptionStartDate
    ? gym.expirationDate ?? gym.nextBillingDate ?? gym.trialEndDate
    : gym.trialEndDate;
  const paidSubscription = Boolean(gym.subscriptionStartDate);

  return (
    <div className="mx-auto w-full max-w-md space-y-4 py-8">
      <header className="text-center">
        <p className="text-[10px] font-black uppercase tracking-[0.3em] text-[#8E8E93]">
          Atlas Gym
        </p>
        <h1 className="mt-3 text-xl font-black">Subscription Expired</h1>
        <p className="mt-2 text-sm font-bold">{gym.gymName}</p>
      </header>

      <section className={`rounded-2xl border p-4 ${card}`}>
        <dl className="space-y-3 text-xs">
          <DetailRow label="Expired on" value={formatDate(expirationDate)} />
          <DetailRow
            label="Previous plan"
            value={paidSubscription ? atlasMonthlyPlan.name : '7-day free trial'}
          />
        </dl>
        <p className="mt-4 border-t border-current/10 pt-3 text-xs text-[#8E8E93]">
          {paidSubscription
            ? 'Your paid subscription has reached its expiration date. Your gym data and history are preserved.'
            : 'Your seven-day trial has ended. Your gym data and history are preserved.'}
        </p>
      </section>

      {role === 'admin' ? (
        <>
          <button
            type="button"
            onClick={onRenew}
            className={`w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider ${primaryButton}`}
          >
            Renew Subscription
          </button>
          <button
            type="button"
            onClick={onViewHistory}
            className="w-full rounded-full border border-current/15 px-4 py-3.5 text-xs font-bold"
          >
            View Payment History
          </button>
        </>
      ) : (
        <p className="rounded-2xl border border-current/10 p-4 text-center text-xs text-[#8E8E93]">
          Ask your gym administrator to renew the subscription. Coaches cannot access billing or renewal.
        </p>
      )}

      <button
        type="button"
        onClick={onLogout}
        className="mx-auto flex items-center gap-2 rounded-full px-4 py-2 text-xs font-semibold text-[#8E8E93]"
      >
        <LogOut className="h-4 w-4" />
        Sign Out
      </button>
    </div>
  );
};

const DetailRow: React.FC<{ label: string; value: string }> = ({ label, value }) => (
  <div className="flex items-start justify-between gap-3">
    <dt className="shrink-0 text-[#8E8E93]">{label}</dt>
    <dd className="max-w-[65%] break-words text-right font-semibold">{value}</dd>
  </div>
);
