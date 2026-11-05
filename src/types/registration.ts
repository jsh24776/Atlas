export type SubscriptionStatus =
  | 'freeTrial'
  | 'active'
  | 'paymentPending'
  | 'expired'
  | 'cancelled';

export interface GymRecord {
  gymId: string;
  gymName: string;
  gymEmail: string;
  contactNumber: string;
  address: string;
  gymType?: string;
  logoDataUrl?: string;
  ownerId: string;
  createdAt: string;
  trialStartDate: string;
  trialEndDate: string;
  subscriptionStatus: SubscriptionStatus;
  subscriptionId?: string;
  subscriptionPlanId?: string;
  subscriptionStartDate?: string;
  nextBillingDate?: string;
  expirationDate?: string;
}

export interface LocalAccount {
  userId: string;
  fullName: string;
  email: string;
  username?: string;
  contactNumber: string;
  role: 'admin' | 'coach';
  gymId: string;
  accountStatus: 'active' | 'disabled';
  passwordSalt: string;
  passwordHash: string;
}

export interface RegisterGymOwnerInput {
  gymName: string;
  gymEmail: string;
  gymContactNumber: string;
  gymAddress: string;
  gymType?: string;
  gymLogoDataUrl?: string;
  ownerName: string;
  ownerEmail: string;
  ownerUsername?: string;
  ownerContactNumber: string;
  password: string;
}

export interface RegistrationData {
  gyms: GymRecord[];
  accounts: LocalAccount[];
  payments: SubscriptionPaymentRecord[];
}

export type SubscriptionPaymentMethod = 'gcash' | 'maya' | 'bankTransfer';
export type SubscriptionPaymentStatus = 'successful' | 'pending' | 'failed' | 'cancelled';

export interface SubscriptionPaymentRecord {
  transactionId: string;
  gymId: string;
  subscriptionId: string;
  planId: string;
  amount: number;
  paymentMethod: SubscriptionPaymentMethod;
  paymentStatus: SubscriptionPaymentStatus;
  referenceNumber: string;
  createdAt: string;
  demoTransaction: true;
  bankReference?: string;
  proofDataUrl?: string;
}

export interface SubmitSubscriptionPaymentInput {
  gymId: string;
  paymentMethod: SubscriptionPaymentMethod;
  outcome: SubscriptionPaymentStatus;
  bankReference?: string;
  proofDataUrl?: string;
}
