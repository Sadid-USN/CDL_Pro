const test = require('node:test');
const assert = require('node:assert/strict');
const {validProof, googleExpiry, appleExpiry, access} = require('../subscriptions');
const {verifyPremium} = require('../index');
const productId = 'one_week_subscription';
const proof = 'sample.payload.signature';
const request = {productId, proof, source: 'app_store'};
const now = Date.now();
const end = now + 600000;

test('reject unknown stores, products, empty proofs and malformed JWS', () => {
  assert.ok(validProof(request));
  assert.ok(validProof({...request,source:'google_play',proof:'example-token'}));
  assert.equal(validProof({...request,source:'google_play',proof:'..'}),false);
  for (const change of [{source:'foo'}, {productId:'unknown'}, {proof:''}, {proof:'fake'}]) {
    assert.equal(validProof({...request, ...change}), false);
  }
});

test('environment cannot be set by caller', async () => {
  process.env.PREMIUM_ENV = 'sandbox';
  const response = {set(){}, json(value){this.body = value;}};
  await verifyPremium({method:'GET', query:{environment:'production'}}, response);
  assert.deepEqual(response.body, {environment:'sandbox'});
});

test('no client supplied duration or indefinite access', () => {
  assert.equal(access(end, now).validForSeconds, 300);
  assert.equal(access(now + 2000, now).validForSeconds, 2);
  for (const value of [now, now - 1, undefined, NaN, Infinity]) {
    assert.equal(access(value, now).active, false);
  }
});

const play = state => ({
  subscriptionState: 'SUBSCRIPTION_STATE_' + state,
  lineItems: [{productId, expiryTime: new Date(end).toISOString()}],
});
test('Play retains paid-through cancellation and grace, denies hold and expiry', () => {
  for (const state of ['ACTIVE','IN_GRACE_PERIOD','CANCELED']) {
    assert.equal(googleExpiry(play(state),productId,false),end);
  }
  for (const state of ['ON_HOLD','PENDING','EXPIRED','PAUSED','UNKNOWN']) {
    assert.equal(googleExpiry(play(state),productId,false),0);
  }
  assert.equal(access(googleExpiry(play('CANCELED'),productId,false), end).active,false);
});

test('Play isolates test purchases and product IDs', () => {
  const data = play('ACTIVE');
  assert.equal(googleExpiry(data, productId, true), 0);
  assert.equal(googleExpiry(data, 'annual_subscription', false), 0);
  data.testPurchase = {};
  assert.equal(googleExpiry(data, productId, true), end);
  assert.equal(googleExpiry(data, productId, false), 0);
});

function apple(status, change = {}, chain = 'original') {
  const original = {originalTransactionId:'original', productId};
  return appleExpiry(request, {
    verifyAndDecodeTransaction: async value => value === proof ? original :
      {...original, expiresDate:end, ...change},
    verifyAndDecodeRenewalInfo: async () => ({...original, gracePeriodExpiresDate:end+1000}),
  }, {getAllSubscriptionStatuses: async () => ({data:[{lastTransactions:[
    {originalTransactionId:chain, status, signedTransactionInfo:'current'},
  ]}]})});
}

test('Apple checks current transaction, revocation, upgrade and signed grace', async () => {
  assert.equal(await apple(1), end);
  assert.equal(await apple(4), end+1000);
  for (const status of [2,3,5]) assert.equal(await apple(status), 0);
  assert.equal(await apple(1, {revocationDate:now}), 0);
  assert.equal(await apple(1, {isUpgraded:true}), 0);
  assert.equal(await apple(1, {}, 'different'), 0);
  assert.equal(await apple(1, {originalTransactionId:'different'}), 0);
  assert.equal(await apple(1, {productId:'unknown'}), 0);
});

test('a bad signature stops processing before querying the store', async () => {
  await assert.rejects(appleExpiry(request, {
    verifyAndDecodeTransaction: async () => {throw Error('invalid signature');},
  }, {}), /invalid signature/);
});
