// Runtime validation coverage for trial status and gym access behavior.
import { describe, expect, it } from 'vitest';
import {
  applySubscriptionPaymentToGym,
  effectiveSubscriptionStatus,
  gymHasFullAccess,
} from './mockRegistration';
import { atlasMonthlyPlan } from './subscriptionPlan';
import type {
  GymRecord,
  SubscriptionPaymentRecord,
  SubscriptionPaymentStatus,
  SubscriptionStatus,
} from '../types/registration';

const trialGym: GymRecord = {
  gymId: 'test_gym',
  gymName: 'Test Gym',
  gymEmail: 'test@example.test',
  contactNumber: '',
  address: '',
  ownerId: 'test_owner',
  createdAt: '2026-04-15T00:00:00.000Z',
  trialStartDate: '2026-04-15T00:00:00.000Z',
  trialEndDate: '2026-04-22T00:00:00.000Z',
  subscriptionStatus: 'freeTrial',
};

describe('gym trial access', () => {
  it('grants access from the trial start until the exact expiry boundary', () => {
    const startsAt = new Date(trialGym.trialStartDate);
    const expiresAt = new Date(trialGym.trialEndDate);

    expect(gymHasFullAccess(trialGym, startsAt)).toBe(true);
    expect(gymHasFullAccess(trialGym, new Date(expiresAt.getTime() - 1))).toBe(true);
    expect(effectiveSubscriptionStatus(trialGym, expiresAt)).toBe('expired');
    expect(gymHasFullAccess(trialGym, expiresAt)).toBe(false);
  });

  it('retains full access for an active subscription', () => {
    const activeGym = { ...trialGym, subscriptionStatus: 'active' as const };

    expect(gymHasFullAccess(activeGym, new Date(trialGym.trialEndDate))).toBe(true);
    expect(effectiveSubscriptionStatus(activeGym, new Date(trialGym.trialEndDate)))
      .toBe('active');
  });

  it('expires a paid subscription at the stored expiration boundary', () => {
    const activeGym: GymRecord = {
      ...trialGym,
      subscriptionStatus: 'active',
      expirationDate: '2026-04-20T00:00:00.000Z',
      nextBillingDate: '2026-04-20T00:00:00.000Z',
    };
    const expiration = new Date(activeGym.expirationDate!);

    expect(
      effectiveSubscriptionStatus(
        activeGym,
        new Date(expiration.getTime() - 1),
      ),
    ).toBe('active');
    expect(effectiveSubscriptionStatus(activeGym, expiration)).toBe('expired');
    expect(gymHasFullAccess(activeGym, expiration)).toBe(false);
  });

  it('expires a paid subscription at its stored expiration boundary', () => {
    const activeGym: GymRecord = {
      ...trialGym,
      subscriptionStatus: 'active',
      expirationDate: '2026-04-20T00:00:00.000Z',
      nextBillingDate: '2026-04-20T00:00:00.000Z',
    };
    const expiration = new Date(activeGym.expirationDate!);

    expect(
      effectiveSubscriptionStatus(
        activeGym,
        new Date(expiration.getTime() - 1),
      ),
    ).toBe('active');
    expect(effectiveSubscriptionStatus(activeGym, expiration)).toBe('expired');
    expect(gymHasFullAccess(activeGym, expiration)).toBe(false);
  });

  it.each<SubscriptionStatus>(['expired', 'cancelled'])(
    'does not grant full access for %s status',
    (subscriptionStatus) => {
      const gym = { ...trialGym, subscriptionStatus };

      expect(gymHasFullAccess(gym, new Date(trialGym.trialStartDate))).toBe(false);
    },
  );

  it('keeps trial access while a payment is pending and expires at the trial boundary', () => {
    const pendingGym = { ...trialGym, subscriptionStatus: 'paymentPending' as const };
    const startsAt = new Date(trialGym.trialStartDate);
    const expiresAt = new Date(trialGym.trialEndDate);

    expect(gymHasFullAccess(pendingGym, startsAt)).toBe(true);
    expect(effectiveSubscriptionStatus(pendingGym, expiresAt)).toBe('expired');
    expect(gymHasFullAccess(pendingGym, expiresAt)).toBe(false);
  });

  it.each<SubscriptionPaymentStatus>([
    'successful',
    'pending',
    'failed',
    'cancelled',
  ])('applies %s demo payment outcome correctly', (paymentStatus) => {
    const now = new Date('2026-01-31T12:00:00.000Z');
    const payment: SubscriptionPaymentRecord = {
      transactionId: 'txn_test',
      gymId: trialGym.gymId,
      subscriptionId: 'subscription_test_gym',
      planId: atlasMonthlyPlan.id,
      amount: atlasMonthlyPlan.price,
      paymentMethod: 'gcash',
      paymentStatus,
      referenceNumber: 'ATLAS-TEST',
      createdAt: now.toISOString(),
      demoTransaction: true,
    };
    const updated = applySubscriptionPaymentToGym(trialGym, payment, now);

    if (paymentStatus === 'successful') {
      expect(updated.subscriptionStatus).toBe('active');
      expect(updated.subscriptionStartDate).toBe(now.toISOString());
      expect(updated.nextBillingDate).toBe('2026-02-28T12:00:00.000Z');
    } else if (paymentStatus === 'pending') {
      expect(updated.subscriptionStatus).toBe('paymentPending');
      expect(updated.subscriptionPlanId).toBeUndefined();
    } else {
      expect(updated.subscriptionStatus).toBe('freeTrial');
      expect(updated.subscriptionPlanId).toBeUndefined();
    }
  });

  it('preserves active access on a failed renewal and extends successful renewals', () => {
    const activeGym: GymRecord = {
      ...trialGym,
      subscriptionStatus: 'active',
      subscriptionId: 'subscription_test_gym',
      subscriptionPlanId: atlasMonthlyPlan.id,
      subscriptionStartDate: '2026-01-10T12:00:00.000Z',
      nextBillingDate: '2026-02-10T12:00:00.000Z',
      expirationDate: '2026-02-10T12:00:00.000Z',
    };
    const now = new Date('2026-02-01T12:00:00.000Z');
    const failedPayment: SubscriptionPaymentRecord = {
      transactionId: 'txn_failed_renewal',
      gymId: activeGym.gymId,
      subscriptionId: activeGym.subscriptionId!,
      planId: atlasMonthlyPlan.id,
      amount: atlasMonthlyPlan.price,
      paymentMethod: 'maya',
      paymentStatus: 'failed',
      referenceNumber: 'ATLAS-FAILED',
      createdAt: now.toISOString(),
      demoTransaction: true,
    };
    const failedRenewal = applySubscriptionPaymentToGym(
      activeGym,
      failedPayment,
      now,
    );
    expect(failedRenewal.subscriptionStatus).toBe('active');
    expect(failedRenewal.expirationDate).toBe(activeGym.expirationDate);

    const successfulRenewal = applySubscriptionPaymentToGym(
      activeGym,
      { ...failedPayment, paymentStatus: 'successful' },
      now,
    );
    expect(successfulRenewal.subscriptionStatus).toBe('active');
    expect(successfulRenewal.subscriptionStartDate)
      .toBe(activeGym.subscriptionStartDate);
    expect(successfulRenewal.expirationDate)
      .toBe('2026-03-10T12:00:00.000Z');
  });

  it('offers one configurable monthly plan at ₱999', () => {
    expect(atlasMonthlyPlan.id).toBe('atlas-monthly');
    expect(atlasMonthlyPlan.price).toBe(999);
    expect(atlasMonthlyPlan.priceLabel).toBe('₱999 / month');
  });
});
