import type {
  GymRecord,
  LocalAccount,
  RegistrationData,
  SubscriptionPaymentRecord,
  SubscriptionStatus,
} from '../types/registration';
import { atlasMonthlyPlan } from './subscriptionPlan';

const STORAGE_KEY = 'atlas_registration_v1';

export const loadRegistrationData = (): RegistrationData => {
  const saved = localStorage.getItem(STORAGE_KEY);
  if (!saved) {
    const now = new Date();
    const demoGym: GymRecord = {
      gymId: 'demo_gym',
      gymName: 'Atlas Demo Gym',
      gymEmail: 'admin@atlas-gym.com',
      contactNumber: '',
      address: '',
      ownerId: 'demo_owner',
      createdAt: now.toISOString(),
      trialStartDate: now.toISOString(),
      trialEndDate: new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString(),
      subscriptionStatus: 'freeTrial',
    };
    const initialData = { gyms: [demoGym], accounts: [], payments: [] };
    persistRegistrationData(initialData);
    return initialData;
  }

  const data = JSON.parse(saved) as Partial<RegistrationData>;
  if (!Array.isArray(data.gyms) || !Array.isArray(data.accounts)) {
    throw new Error('Saved gym registration data is invalid.');
  }
  let migrated = false;
  const now = new Date();
  const gyms = data.gyms.map((gym) => {
    if (gym.trialStartDate && gym.trialEndDate && gym.subscriptionStatus) {
      return gym;
    }
    migrated = true;
    const start = now.toISOString();
    return {
      ...gym,
      trialStartDate: start,
      trialEndDate: new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString(),
      subscriptionStatus: 'freeTrial' as const,
    };
  });
  const payments = Array.isArray(data.payments) ? data.payments : [];
  if (!Array.isArray(data.payments)) migrated = true;
  const registrationData = { gyms, accounts: data.accounts, payments };
  if (!gyms.some((gym) => gym.gymId === 'demo_gym')) {
    const start = now.toISOString();
    gyms.push({
      gymId: 'demo_gym',
      gymName: 'Atlas Demo Gym',
      gymEmail: 'admin@atlas-gym.com',
      contactNumber: '',
      address: '',
      ownerId: 'demo_owner',
      createdAt: start,
      trialStartDate: start,
      trialEndDate: new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString(),
      subscriptionStatus: 'freeTrial',
    });
    migrated = true;
  }
  if (migrated) persistRegistrationData(registrationData);
  return registrationData;
};

const createSalt = (): string => {
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');
};

export const hashPassword = async (salt: string, password: string): Promise<string> => {
  const bytes = new TextEncoder().encode(`${salt}:${password}`);
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(digest), (byte) =>
    byte.toString(16).padStart(2, '0'),
  ).join('');
};

export const createLocalAccount = async (
  account: Omit<LocalAccount, 'passwordSalt' | 'passwordHash'>,
  password: string,
): Promise<LocalAccount> => {
  const passwordSalt = createSalt();
  return {
    ...account,
    passwordSalt,
    passwordHash: await hashPassword(passwordSalt, password),
  };
};

export const persistRegistrationData = (data: RegistrationData): void => {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
};

export const effectiveSubscriptionStatus = (
  gym: GymRecord,
  now: Date = new Date(),
): SubscriptionStatus => {
  const paidExpiration = gym.expirationDate ?? gym.nextBillingDate;
  if (
    gym.subscriptionStatus === 'active' &&
    paidExpiration &&
    now.getTime() >= Date.parse(paidExpiration)
  ) {
    return 'expired';
  }
  if (
    (gym.subscriptionStatus === 'freeTrial' ||
      gym.subscriptionStatus === 'paymentPending') &&
    now.getTime() >= Date.parse(gym.trialEndDate)
  ) {
    return 'expired';
  }
  return gym.subscriptionStatus;
};

export const gymHasFullAccess = (gym: GymRecord, now: Date = new Date()): boolean => {
  const currentStatus = effectiveSubscriptionStatus(gym, now);
  if (currentStatus === 'active') return true;
  return (
    (currentStatus === 'freeTrial' || currentStatus === 'paymentPending') &&
    now.getTime() >= Date.parse(gym.trialStartDate) &&
    now.getTime() < Date.parse(gym.trialEndDate)
  );
};

export const applySubscriptionPaymentToGym = (
  gym: GymRecord,
  payment: SubscriptionPaymentRecord,
  now: Date,
): GymRecord => {
  if (payment.paymentStatus === 'pending') {
    return gym.subscriptionStatus === 'active'
      ? gym
      : { ...gym, subscriptionStatus: 'paymentPending' };
  }
  if (payment.paymentStatus !== 'successful') return gym;

  const currentPaidExpiration = gym.expirationDate ?? gym.nextBillingDate;
  const hasUnexpiredPaidEntitlement =
    gym.subscriptionStatus === 'active' &&
    (!currentPaidExpiration || now.getTime() < Date.parse(currentPaidExpiration));
  const renewalBase = hasUnexpiredPaidEntitlement && currentPaidExpiration
    ? new Date(currentPaidExpiration)
    : now;
  const nextBillingDate = new Date(renewalBase);
  const originalDay = nextBillingDate.getDate();
  nextBillingDate.setMonth(nextBillingDate.getMonth() + 1);
  if (nextBillingDate.getDate() !== originalDay) nextBillingDate.setDate(0);

  return {
    ...gym,
    subscriptionStatus: 'active',
    subscriptionId: payment.subscriptionId,
    subscriptionPlanId: payment.planId || atlasMonthlyPlan.id,
    subscriptionStartDate: hasUnexpiredPaidEntitlement
      ? gym.subscriptionStartDate ?? now.toISOString()
      : now.toISOString(),
    nextBillingDate: nextBillingDate.toISOString(),
    expirationDate: nextBillingDate.toISOString(),
  };
};
