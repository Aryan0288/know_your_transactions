const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { prepare, property, releaseVersion } = require('./prepare-release.cjs');

test('uses the pubspec build number and rejects missing or invalid Android codes', () => {
  assert.deepEqual(releaseVersion('version: 1.0.13+13\r\n'), { name: '1.0.13', code: 13 });
  assert.deepEqual(releaseVersion('version: 1.0.14-beta.1+14\n'), { name: '1.0.14-beta.1', code: 14 });
  assert.throws(() => releaseVersion('version: 1.0.13'), /positive build number/);
  assert.throws(() => releaseVersion('version: 1.0.13+0'), /positive build number/);
  assert.throws(() => releaseVersion('version: 1.0.13+2100000001'), /Google Play limit/);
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
    fs.writeFileSync(path.join(root, 'pubspec.yaml'), 'version: 1.0.13+13\n');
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
    assert.equal(outputs, 'VERSION_CODE=13\nRELEASE_NAME=1.0.13 (13)\n');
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
  const trackInputs = Array.from(workflow.matchAll(/^\s+tracks?:\s*(.+)$/gm), match => match[0].trim());
  assert.deepEqual(trackInputs, ['tracks: alpha-sequential']);
  assert.doesNotMatch(workflow, /--build-number\b/);
  assert.doesNotMatch(workflow, /pull_request_target|pull_request:/);
  assert.match(workflow, /environment: closed-testing/);
  assert.match(workflow, /persist-credentials: false/);
  for (const use of workflow.matchAll(/uses: ([^\n]+)/g)) assert.match(use[1], /@[a-f0-9]{40}( |$)/);
});
