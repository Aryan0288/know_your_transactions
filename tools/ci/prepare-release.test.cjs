const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { prepare, property, versionCode } = require('./prepare-release.cjs');

test('version codes increase across time and reject invalid values', () => {
  assert.ok(versionCode(Date.UTC(2026, 10, 30)) > 11);
  assert.equal(versionCode(Date.UTC(2026, 10, 30, 0, 0, 1)), versionCode(Date.UTC(2026, 10, 30)) + 1);
  assert.throws(() => versionCode(Date.UTC(2020, 0, 1)));
  assert.throws(() => versionCode(NaN));
});

test('Java properties preserve delimiters, slashes and control characters', () => {
  assert.equal(property(' secret:=\\\n\r\t'), '\\ secret\\:\\=\\\\\\n\\r\\t');
  assert.equal(property('café'), 'caf\\u00e9');
});

test('missing credentials fail before files are created', () => {
  assert.throws(() => prepare({}), /ANDROID_KEYSTORE_BASE64/);
});

test('prepares signing without including credentials in public outputs', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'play-ci-test-'));
  try {
    fs.mkdirSync(path.join(root, 'android'));
    fs.writeFileSync(path.join(root, 'pubspec.yaml'), 'version: 1.0.12+12\n');
    const env = {
      ANDROID_KEYSTORE_BASE64: Buffer.alloc(64, 1).toString('base64'),
      ANDROID_STORE_PASSWORD: 'test-only-store', ANDROID_KEY_PASSWORD: 'test-only-key',
      ANDROID_KEY_ALIAS: 'upload',
      PLAY_SERVICE_ACCOUNT_JSON: JSON.stringify({type:'service_account',client_email:'test@example.invalid',private_key:'test-only-key'}),
      RUNNER_TEMP: path.join(root, 'private'), GITHUB_ENV: path.join(root, 'github-env'),
    };
    prepare(env, root);
    assert.equal(fs.readFileSync(path.join(env.RUNNER_TEMP, 'upload-keystore.jks')).length, 64);
    const outputs = fs.readFileSync(env.GITHUB_ENV, 'utf8');
    assert.match(outputs, /VERSION_CODE=\d+\nRELEASE_NAME=1.0.12/);
    assert.doesNotMatch(outputs, /test-only|private_key|storePassword/);
    assert.match(fs.readFileSync(path.join(root, 'android/key.properties'), 'utf8'), /keyAlias=upload/);
    assert.throws(() => prepare({...env,PLAY_SERVICE_ACCOUNT_JSON:'invalid'}, root), /not valid JSON/);
    assert.throws(() => prepare({...env,ANDROID_KEYSTORE_BASE64:'!invalid!'}, root), /not valid base64/);
  } finally {
    fs.rmSync(root, {recursive:true,force:true});
  }
});

test('release workflow cannot target production or untrusted pull requests', () => {
  const workflow = fs.readFileSync(path.join(__dirname, '../../.github/workflows/closed-testing.yml'), 'utf8');
  assert.match(workflow, /track: alpha\n/);
  assert.doesNotMatch(workflow, /track: production|pull_request_target|pull_request:/);
  assert.match(workflow, /environment: closed-testing/);
  assert.match(workflow, /persist-credentials: false/);
  for (const use of workflow.matchAll(/uses: ([^\n]+)/g)) assert.match(use[1], /@[a-f0-9]{40}( |$)/);
});
