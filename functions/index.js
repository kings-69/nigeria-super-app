const { onDocumentUpdated, onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();
const db = getFirestore();

const COMMISSION = 0.15;

// ─── 1. COMMISSION + WALLET ON RIDE COMPLETED ────────────────
exports.onRideCompleted = onDocumentUpdated('rides/{rideId}', async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status === after.status || after.status !== 'completed') return;

  const driverId = after.driver_id;
  if (!driverId) return;

  const fare = after.fare || 0;
  const paymentMethod = after.payment_method || 'cash';
  const driverEarnings = fare * (1 - COMMISSION);
  const commission = fare * COMMISSION;

  const driverRef = db.collection('drivers').doc(driverId);

  if (paymentMethod === 'card') {
    // Card: credit driver wallet immediately, commission already collected
    await driverRef.set({
      wallet: {
        balance: FieldValue.increment(driverEarnings),
        total_earned: FieldValue.increment(fare),
        pending_commission: 0,
      },
      total_trips: FieldValue.increment(1),
    }, { merge: true });
  } else {
    // Cash: driver collects full fare in cash, owes commission to platform
    await driverRef.set({
      wallet: {
        pending_commission: FieldValue.increment(commission),
        total_earned: FieldValue.increment(fare),
        cash_trips_unpaid: FieldValue.increment(1),
      },
      total_trips: FieldValue.increment(1),
    }, { merge: true });
  }

  await db.collection('app_stats').doc('totals').set({
    totalRevenue: FieldValue.increment(fare),
  }, { merge: true });
});

// ─── 2. FRAUD FLAG: AUTO-REVIEW AFTER THRESHOLD ──────────────
exports.onFraudFlagUpdated = onDocumentUpdated('fraud_flags/{driverId}', async (event) => {
  const after = event.data.after.data();
  const driverId = event.params.driverId;

  const suspiciousCancellations = after.suspicious_cancellations || 0;
  const offPlatformReports = after.off_platform_reports || 0;

  const shouldReview = suspiciousCancellations >= 3 || offPlatformReports >= 3;
  if (!shouldReview) return;

  const driverDoc = await db.collection('drivers').doc(driverId).get();
  if (!driverDoc.exists) return;
  if (driverDoc.data().status === 'under_review') return;

  await db.collection('drivers').doc(driverId).update({ status: 'under_review' });

  await db.collection('admin_alerts').add({
    type: 'driver_auto_review',
    driver_id: driverId,
    suspicious_cancellations: suspiciousCancellations,
    off_platform_reports: offPlatformReports,
    created_at: new Date().toISOString(),
    resolved: false,
  });

  const fcmToken = driverDoc.data().fcm_token;
  if (fcmToken) {
    try {
      await getMessaging().send({
        token: fcmToken,
        notification: { title: 'Account Under Review', body: 'Your account is under review. Contact support.' },
        data: { type: 'account_under_review' },
      });
    } catch (_) {}
  }
});

// ─── 3. OFF-PLATFORM REPORT CREATED → FLAG DRIVER ────────────
// Triggered when a customer writes to reports/{rideId}.
// Increments fraud_flags via Admin SDK (client cannot write fraud_flags).
exports.onReportCreated = onDocumentCreated('reports/{rideId}', async (event) => {
  const report = event.data.data();
  const driverId = report.driver_uid;
  if (!driverId) return;

  try {
    await db.collection('fraud_flags').doc(driverId).set({
      off_platform_reports: FieldValue.increment(1),
      last_flagged: new Date().toISOString(),
    }, { merge: true });

    await db.collection('admin_alerts').add({
      type: report.type || 'off_platform_payment',
      ride_id: report.ride_id,
      driver_id: driverId,
      customer_id: report.customer_uid,
      created_at: new Date().toISOString(),
      resolved: false,
    });
  } catch (e) {
    console.error('onReportCreated error:', e);
  }
});

// ─── 4. SUSPICIOUS CANCELLATION → FLAG DRIVER ────────────────
// Triggered when a cancellation with in_progress:true is written.
exports.onCancellationCreated = onDocumentCreated('cancellations/{id}', async (event) => {
  const data = event.data.data();
  if (!data.in_progress) return; // only flag in-progress cancellations
  const driverId = data.driver_id;
  if (!driverId) return;

  try {
    await db.collection('fraud_flags').doc(driverId).set({
      suspicious_cancellations: FieldValue.increment(1),
      last_flagged: new Date().toISOString(),
    }, { merge: true });

    await db.collection('admin_alerts').add({
      type: 'suspicious_cancellation_in_progress',
      driver_id: driverId,
      ride_id: data.ride_id,
      created_at: new Date().toISOString(),
      resolved: false,
    });
  } catch (e) {
    console.error('onCancellationCreated error:', e);
  }
});

// ─── 5. WITHDRAWAL REQUEST → PROCESS PAYOUT ──────────────────
// Triggered when driver submits a withdrawal request.
// Server reads actual wallet balance, deducts commission, validates minimum,
// then initiates Paystack Transfer. Client-sent amount is IGNORED.
exports.onWithdrawalRequested = onDocumentCreated(
  'withdrawals/{driverId}/requests/{requestId}', async (event) => {
  const driverId = event.params.driverId;
  const requestRef = event.data.ref;

  try {
    const driverDoc = await db.collection('drivers').doc(driverId).get();
    if (!driverDoc.exists) {
      await requestRef.update({ status: 'failed', reason: 'driver_not_found' });
      return;
    }
    const d = driverDoc.data();
    const wallet = d.wallet || {};
    const balance = wallet.balance || 0;
    const pendingCommission = wallet.pending_commission || 0;
    const netAmount = balance - pendingCommission;
    const bankAccount = d.bank_account;

    if (!bankAccount || !bankAccount.account_number) {
      await requestRef.update({ status: 'failed', reason: 'no_bank_account' });
      return;
    }
    if (netAmount < 1000) {
      await requestRef.update({ status: 'failed', reason: 'insufficient_balance' });
      return;
    }

    // Deduct wallet atomically before initiating transfer
    await db.collection('drivers').doc(driverId).update({
      'wallet.balance': FieldValue.increment(-balance),
      'wallet.pending_commission': 0,
    });

    // Update request with server-calculated amount and bank details
    await requestRef.update({
      amount: netAmount,
      commission_deducted: pendingCommission,
      bank_name: bankAccount.bank_name,
      account_number: bankAccount.account_number,
      account_name: bankAccount.account_name,
      status: 'processing',
      processed_at: new Date().toISOString(),
    });

    // TODO: Call Paystack Transfer API here using secret key from environment
    // const paystackSecret = process.env.PAYSTACK_SECRET_KEY;
    // await initiatePaystackTransfer(paystackSecret, netAmount, bankAccount);

  } catch (e) {
    console.error('onWithdrawalRequested error:', e);
    try { await requestRef.update({ status: 'failed', reason: 'internal_error' }); } catch (_) {}
  }
});

// ─── 6. SEND FCM ON RIDE REQUEST ─────────────────────────────
exports.onRideRequested = onDocumentCreated('rides/{rideId}', async (event) => {
  const ride = event.data.data();
  if (ride.status !== 'requested') return;

  const driversSnap = await db.collection('drivers')
    .where('is_online', '==', true)
    .where('is_vehicle_full', '==', false)
    .where('status', '==', 'active')
    .limit(50)
    .get();

  const tokens = driversSnap.docs
    .map(d => d.data().fcm_token)
    .filter(Boolean);

  if (tokens.length === 0) return;

  const pickup = (ride.pickup_location || '').split('|')[0];
  const fare = ride.fare || 0;

  try {
    await getMessaging().sendEachForMulticast({
      notification: {
        title: 'New Ride Request',
        body: `Pickup: ${pickup} — ₦${Math.round(fare)}`,
      },
      data: { rideId: event.params.rideId, type: 'ride_request' },
      tokens,
    });
  } catch (e) {
    console.error('FCM error:', e);
  }
});

// ─── 7. AUTO-CANCEL STALE RIDES ──────────────────────────────
exports.autoCancelStaleRides = onSchedule('every 1 minutes', async () => {
  const fiveMinutesAgo = new Date(Date.now() - 5 * 60 * 1000).toISOString();
  const stale = await db.collection('rides')
    .where('status', '==', 'requested')
    .where('created_at', '<', fiveMinutesAgo)
    .limit(50)
    .get();
  if (stale.empty) return;
  const batch = db.batch();
  stale.docs.forEach(doc => batch.update(doc.ref, {
    status: 'cancelled',
    cancel_reason: 'No driver found within 5 minutes',
    cancelled_at: new Date().toISOString(),
  }));
  await batch.commit();
  console.log(`Auto-cancelled ${stale.size} stale rides`);
});

// ─── 8. WEEKLY EARNINGS SUMMARY ──────────────────────────────
exports.weeklyEarningsSummary = onSchedule('every monday 07:00', async () => {
  const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();
  const driversSnap = await db.collection('drivers').where('status', '==', 'active').get();

  for (const driverDoc of driversSnap.docs) {
    const driverId = driverDoc.id;
    const ridesSnap = await db.collection('rides')
      .where('driver_id', '==', driverId)
      .where('status', '==', 'completed')
      .where('created_at', '>=', weekAgo)
      .get();
    if (ridesSnap.empty) continue;

    const totalFare = ridesSnap.docs.reduce((s, d) => s + (d.data().fare || 0), 0);
    const driverPayout = totalFare * (1 - COMMISSION);

    await db.collection('drivers').doc(driverId).collection('weekly_summaries').add({
      week_start: weekAgo,
      week_end: new Date().toISOString(),
      total_trips: ridesSnap.size,
      gross_fare: totalFare,
      driver_payout: driverPayout,
      platform_fee: totalFare * COMMISSION,
      created_at: new Date().toISOString(),
    });

    const fcmToken = driverDoc.data().fcm_token;
    if (fcmToken) {
      try {
        await getMessaging().send({
          token: fcmToken,
          notification: {
            title: 'Weekly Earnings Summary',
            body: `You completed ${ridesSnap.size} trips and earned ₦${Math.round(driverPayout)} this week!`,
          },
          data: { type: 'weekly_summary' },
        });
      } catch (_) {}
    }
  }
  console.log(`Weekly summaries generated for ${driversSnap.size} drivers`);
});
