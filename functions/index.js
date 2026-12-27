const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const {onRequest} = require('firebase-functions/v2/https');
const {defineSecret, defineString} = require('firebase-functions/params');
const {GoogleAuth} = require('google-auth-library');
const {SignedDataVerifier, AppStoreServerAPIClient, Environment} =
  require('@apple/app-store-server-library');
const {validProof, appleExpiry, googleExpiry, access} = require('./subscriptions');

const key = defineSecret('APPLE_IAP_PRIVATE_KEY');
const issuer = defineString('APPLE_ISSUER_ID');
const keyId = defineString('APPLE_KEY_ID');
const appId = defineString('APPLE_APP_ID');
const mode = defineString('PREMIUM_ENV');
const bundle = 'com.darulasar.cdlProApp';
const packageName = 'com.darulasar.cdl_pro';
const roots = ['G2', 'G3'].map(name =>
  readFileSync(join(__dirname, 'AppleRootCA-' + name + '.cer')));
const google = new GoogleAuth({scopes: ['https://www.googleapis.com/auth/androidpublisher']});

async function play(body, sandbox) {
  const url = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/' +
    packageName + '/purchases/subscriptionsv2/tokens/' + encodeURIComponent(body.proof);
  const client = await google.getClient();
  const response = await client.request({url, timeout: 8000, retry: false,
    validateStatus: code => [200, 404, 410].includes(code)});
  return response.status === 200 ? googleExpiry(response.data, body.productId, sandbox) : 0;
}

function apple(body, sandbox) {
  const env = sandbox ? Environment.SANDBOX : Environment.PRODUCTION;
  const verifier = new SignedDataVerifier(roots, true, env, bundle, Number(appId.value()));
  const api = new AppStoreServerAPIClient(key.value(), keyId.value(), issuer.value(), bundle, env);
  return appleExpiry(body, verifier, api);
}

exports.verifyPremium = onRequest({
  region: 'us-central1', secrets: [key], maxInstances: 3, timeoutSeconds: 20,
}, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const environment = mode.value();
  if (!['sandbox', 'production'].includes(environment)) return res.sendStatus(503);
  if (req.method === 'GET') return res.json({environment});
  if (req.method !== 'POST' || !req.is('application/json') ||
      !req.body || !validProof(req.body)) return res.sendStatus(400);
  try {
    const sandbox = environment === 'sandbox';
    const expiry = await (req.body.source === 'app_store'
      ? apple(req.body, sandbox) : play(req.body, sandbox));
    return res.json({environment, ...access(expiry)});
  } catch {
    // Store SDK errors can contain the purchase token, URL or signed payload.
    return res.status(503).json({error: 'verification_unavailable'});
  }
});
