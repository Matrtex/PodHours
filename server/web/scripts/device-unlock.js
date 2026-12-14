// 设备本地识别与型号别名修正交互逻辑。

const encoder = new TextEncoder();
const decoder = new TextDecoder();
const bytes = (buffer) => new Uint8Array(buffer);
const pack = (buffer) => btoa(String.fromCharCode(...bytes(buffer)));
const unpack = (value) => Uint8Array.from(atob(value), (letter) => letter.charCodeAt(0));
const same = (first, second) =>
  first.length === second.length &&
  first.reduce((difference, byte, index) => difference | (byte ^ second[index]), 0) === 0;
const random = () => crypto.getRandomValues(new Uint8Array(32));

async function verifyContext(response, authData, type, challenge) {
  const client = JSON.parse(decoder.decode(response.clientDataJSON));
  const encoded = pack(challenge).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
  const data = bytes(authData);
  const rpHash = bytes(await crypto.subtle.digest('SHA-256', encoder.encode(location.hostname)));
  if (
    client.type !== type ||
    client.challenge !== encoded ||
    client.origin !== location.origin ||
    client.crossOrigin ||
    data.length < 37 ||
    !same(data.subarray(0, 32), rpHash) ||
    (data[32] & 5) !== 5
  ) {
    throw new Error('Invalid authenticator response');
  }
  return data;
}

export async function platformUnlockAvailable() {
  return (
    location.protocol === 'https:' &&
    typeof PublicKeyCredential !== 'undefined' &&
    (await PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable())
  );
}

export async function registerUnlockCredential(signal) {
  const challenge = random();
  const credential = await navigator.credentials.create({
    signal,
    publicKey: {
      challenge,
      rp: { name: 'PodHours', id: location.hostname },
      user: { id: random(), name: 'podhours-local', displayName: 'PodHours' },
      pubKeyCredParams: [{ type: 'public-key', alg: -7 }],
      authenticatorSelection: {
        authenticatorAttachment: 'platform',
        residentKey: 'discouraged',
        userVerification: 'required',
      },
      attestation: 'none',
      timeout: 60_000,
    },
  });
  const response = credential?.response;
  if (!response || response.getPublicKeyAlgorithm?.() !== -7) throw new Error('Platform key unavailable');
  await verifyContext(response, response.getAuthenticatorData(), 'webauthn.create', challenge);
  const key = response.getPublicKey();
  if (!key) throw new Error('Platform key unavailable');
  return { id: pack(credential.rawId), key: pack(key) };
}

function ecdsaSignature(buffer) {
  const der = bytes(buffer);
  if (der[0] !== 0x30 || der[1] !== der.length - 2) throw new Error('Invalid P-256 signature');
  const signature = new Uint8Array(64);
  let offset = 2;
  for (let component = 0; component < 2; component += 1) {
    if (der[offset++] !== 2) throw new Error('Invalid P-256 integer');
    const length = der[offset++];
    if (!length || length > 33 || offset + length > der.length || der[offset] & 0x80) {
      throw new Error('Invalid P-256 integer length');
    }
    const start = der[offset] === 0 && length > 1 ? offset + 1 : offset;
    if (offset + length - start > 32) throw new Error('Invalid P-256 integer length');
    signature.set(der.subarray(start, offset + length), (component + 1) * 32 - (offset + length - start));
    offset += length;
  }
  if (offset !== der.length) throw new Error('Invalid P-256 signature length');
  return signature;
}

export async function verifyUnlockCredential(saved, signal) {
  const challenge = random();
  const id = unpack(saved.id);
  const credential = await navigator.credentials.get({
    signal,
    publicKey: {
      challenge,
      rpId: location.hostname,
      timeout: 60_000,
      userVerification: 'required',
      allowCredentials: [{ id, type: 'public-key', transports: ['internal'] }],
    },
  });
  if (!credential || !same(bytes(credential.rawId), id)) return false;
  const response = credential.response;
  const auth = await verifyContext(response, response.authenticatorData, 'webauthn.get', challenge);
  const clientHash = bytes(await crypto.subtle.digest('SHA-256', response.clientDataJSON));
  const signed = new Uint8Array(auth.length + clientHash.length);
  signed.set(auth);
  signed.set(clientHash, auth.length);
  const key = await crypto.subtle.importKey('spki', unpack(saved.key), { name: 'ECDSA', namedCurve: 'P-256' }, false, [
    'verify',
  ]);
  return crypto.subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, key, ecdsaSignature(response.signature), signed);
}

export async function pinVerifier(pin, salt) {
  const key = await crypto.subtle.importKey('raw', encoder.encode(pin), 'PBKDF2', false, ['deriveBits']);
  const verifier = await crypto.subtle.deriveBits(
    {
      name: 'PBKDF2',
      salt: salt ? unpack(salt) : random(),
      iterations: 600_000,
      hash: 'SHA-256',
    },
    key,
    256
  );
  return pack(verifier);
}

export function newPinSalt() {
  return pack(random());
}
