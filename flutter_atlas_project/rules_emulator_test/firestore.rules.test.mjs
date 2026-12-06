import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { collection, doc, getDocs, query, setDoc, where } from 'firebase/firestore';

const projectId = 'demo-atlas';
let testEnv;

before(async () => {
  const [host, portText] = process.env.FIRESTORE_EMULATOR_HOST.split(':');
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      host,
      port: Number(portText),
      rules: await readFile(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', 'coach-1'), {
      gymId: 'gym-1',
      role: 'coach',
      isActive: true,
    });
    await setDoc(doc(db, 'schedules', 'owned-session'), {
      gymId: 'gym-1',
      coachId: 'coach-1',
      clientId: 'client-1',
      status: 'scheduled',
    });
    await setDoc(doc(db, 'schedules', 'other-coach-session'), {
      gymId: 'gym-1',
      coachId: 'coach-2',
      clientId: 'client-1',
      status: 'scheduled',
    });
  });
});

after(async () => {
  await testEnv?.cleanup();
});

test('bulk-save preflight needs the coachId query constraint', async () => {
  const db = testEnv.authenticatedContext('coach-1').firestore();
  const schedules = collection(db, 'schedules');
  const withCoachConstraint = query(
    schedules,
    where('gymId', '==', 'gym-1'),
    where('coachId', '==', 'coach-1'),
    where('clientId', '==', 'client-1'),
  );
  const withoutCoachConstraint = query(
    schedules,
    where('gymId', '==', 'gym-1'),
    where('clientId', '==', 'client-1'),
  );

  const result = await assertSucceeds(getDocs(withCoachConstraint));
  assert.equal(result.size, 1);
  await assertFails(getDocs(withoutCoachConstraint));
});
