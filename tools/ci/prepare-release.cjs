const fs = require('node:fs');
const path = require('node:path');

const epoch = Date.UTC(2020, 0, 1);

function versionCode(now = Date.now()) {
  // Time-based codes survive workflow recreation and reruns. Publishing jobs are
  // serialized, so each build advances without committing pubspec.yaml changes.
  const value = Math.floor((now - epoch) / 1000);
  if (!Number.isInteger(value) || value <= 11 || value > 2100000000) {
    throw new Error('Generated Android version code is outside the allowed range.');
  }
  return value;
}

function property(value) {
  return value.replaceAll('\\', '\\\\').replaceAll('\r', '\\r')
    .replaceAll('\n', '\\n').replaceAll('\t', '\\t')
    .replaceAll('=', '\\=').replaceAll(':', '\\:')
    .replace(/^ +/, spaces => '\\ '.repeat(spaces.length))
    .replace(/[^\x20-\x7e]/g, character => `\\u${character.charCodeAt(0).toString(16).padStart(4, '0')}`);
}

function prepare(env = process.env, root = process.cwd()) {
  const required = [
    'ANDROID_KEYSTORE_BASE64', 'ANDROID_STORE_PASSWORD',
    'ANDROID_KEY_PASSWORD', 'ANDROID_KEY_ALIAS', 'PLAY_SERVICE_ACCOUNT_JSON',
    'RUNNER_TEMP', 'GITHUB_ENV',
  ];
  for (const name of required) {
    if (!env[name]) throw new Error(`Missing required Actions secret or runtime variable: ${name}`);
  }
  let credentials;
  try { credentials = JSON.parse(env.PLAY_SERVICE_ACCOUNT_JSON); }
  catch { throw new Error('PLAY_SERVICE_ACCOUNT_JSON is not valid JSON.'); }
  if (credentials.type !== 'service_account' || !credentials.client_email || !credentials.private_key) {
    throw new Error('PLAY_SERVICE_ACCOUNT_JSON must contain a Google service account key.');
  }
  const encoded = env.ANDROID_KEYSTORE_BASE64.replace(/\s/g, '');
  if (encoded.length % 4 !== 0 || !/^[A-Za-z0-9+/]+={0,2}$/.test(encoded)) {
    throw new Error('ANDROID_KEYSTORE_BASE64 is not valid base64.');
  }
  const keystore = Buffer.from(encoded, 'base64');
  if (keystore.length < 32) throw new Error('Upload keystore is empty or incomplete.');
  const manifest = fs.readFileSync(path.join(root, 'pubspec.yaml'), 'utf8');
  const version = manifest.match(/^version:\s*([0-9A-Za-z.+-]+)\s*$/m)?.[1]?.split('+')[0];
  if (!version) throw new Error('pubspec.yaml must contain a valid version.');
  const code = versionCode();
  fs.mkdirSync(env.RUNNER_TEMP, { recursive: true });
  const storeFile = path.join(env.RUNNER_TEMP, 'upload-keystore.jks');
  fs.writeFileSync(storeFile, keystore, { mode: 0o600 });
  fs.writeFileSync(path.join(env.RUNNER_TEMP, 'play-service-account.json'), JSON.stringify(credentials), { mode: 0o600 });
  const properties = {
    storeFile, storePassword: env.ANDROID_STORE_PASSWORD,
    keyPassword: env.ANDROID_KEY_PASSWORD, keyAlias: env.ANDROID_KEY_ALIAS,
  };
  fs.writeFileSync(path.join(root, 'android/key.properties'),
    Object.entries(properties).map(([key, value]) => `${key}=${property(value)}`).join('\n') + '\n', { mode: 0o600 });
  fs.appendFileSync(env.GITHUB_ENV, `VERSION_CODE=${code}\nRELEASE_NAME=${version} (${code})\n`);
  console.log(`Prepared signed release ${version} (${code}) for closed testing alpha.`);
}

if (require.main === module) {
  try { prepare(); }
  catch (error) { console.error(error.message); process.exitCode = 1; }
}
module.exports = { versionCode, property, prepare };
