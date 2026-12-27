// Run explicitly with the functions emulator in a demo project.
const assert = require('node:assert/strict');
async function smoke() {
  const url = 'http://127.0.0.1:5001/demo-cdl-premium/us-central1/verifyPremium';
  const info = await fetch(url);
  assert.equal(info.status, 200);
  assert.equal((await info.json()).environment, 'sandbox');
  const post = body => fetch(url, {
    method: 'POST', headers: {'Content-Type':'application/json'},body:JSON.stringify(body),
  });
  const invalid = await post({active:true, validForSeconds:999});
  assert.equal(invalid.status, 400);
  const forged = await post({source:'app_store', productId:'one_week_subscription',
    proof:'fake.test.signature'});
  assert.equal(forged.status,503);
  assert.equal((await forged.json()).active,undefined);
}
if (process.argv.includes('--smoke')) smoke().catch(() => {
  process.exitCode = 1;
});
