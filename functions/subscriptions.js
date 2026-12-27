const {Status} = require('@apple/app-store-server-library');

const products = new Set([
  'annual_subscription', 'one_month_subscription', 'one_week_subscription',
  'six_months_subscription', 'three_months_subscription',
]);

function validProof({source, productId, proof} = {}) {
  return products.has(productId) && typeof proof === 'string' &&
    proof.length <= 16384 && (source === 'app_store'
      ? /^[\w-]+\.[\w-]+\.[\w-]+$/.test(proof)
      : source === 'google_play' && /^[\w-][\w.:-]*$/.test(proof));
}

function googleExpiry(subscription, productId, sandbox) {
  if (!products.has(productId) || Boolean(subscription.testPurchase) !== sandbox ||
      !['SUBSCRIPTION_STATE_ACTIVE', 'SUBSCRIPTION_STATE_CANCELED',
        'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'].includes(subscription.subscriptionState)) {
    return 0;
  }
  return Math.max(0, ...(subscription.lineItems ?? [])
    .filter(item => item.productId === productId)
    .map(item => Date.parse(item.expiryTime) || 0));
}

async function appleExpiry({proof, productId}, verifier, api) {
  // Verify the submitted JWS before using its subscription chain identifier.
  const original = await verifier.verifyAndDecodeTransaction(proof);
  const id = original.originalTransactionId;
  if (!id || original.productId !== productId || !products.has(productId)) return 0;
  const response = await api.getAllSubscriptionStatuses(id);
  for (const group of response.data ?? []) {
    for (const item of group.lastTransactions ?? []) {
      if (item.originalTransactionId !== id ||
          ![Status.ACTIVE, Status.BILLING_GRACE_PERIOD].includes(item.status)) continue;
      const current = await verifier.verifyAndDecodeTransaction(item.signedTransactionInfo);
      if (current.originalTransactionId !== id || !products.has(current.productId) ||
          current.revocationDate != null || current.isUpgraded) continue;
      if (item.status === Status.ACTIVE) return current.expiresDate;
      const renewal = await verifier.verifyAndDecodeRenewalInfo(item.signedRenewalInfo);
      if (renewal.originalTransactionId === id) return renewal.gracePeriodExpiresDate;
    }
  }
  return 0;
}

function access(expiry, now = Date.now()) {
  const seconds = Number.isSafeInteger(expiry) ? Math.floor((expiry - now) / 1000) : 0;
  return {active: seconds > 0, validForSeconds: Math.max(0, Math.min(300, seconds))};
}

module.exports = {validProof, googleExpiry, appleExpiry, access};
