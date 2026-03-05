import { createHmac } from 'node:crypto';
import type { APIRoute } from 'astro';

export const prerender = false;

/**
 * DiscourseConnect SSO Endpoint
 *
 * Flow:
 * 1. User clicks "Login" on Discourse → redirected here with `sso` + `sig` params
 * 2. This endpoint verifies the signature
 * 3. Checks if the user is authenticated (Cognito session)
 * 4. If authenticated: signs user payload and redirects back to Discourse
 * 5. If not authenticated: redirects to login page, then back here after login
 */

const DISCOURSE_SSO_SECRET = import.meta.env.DISCOURSE_SSO_SECRET ?? '';
const DISCOURSE_URL = import.meta.env.PUBLIC_DISCOURSE_URL ?? '';

function verifySignature(payload: string, signature: string): boolean {
  const hmac = createHmac('sha256', DISCOURSE_SSO_SECRET);
  hmac.update(payload);
  const expectedSig = hmac.digest('hex');
  // Use timing-safe comparison to prevent timing attacks
  if (expectedSig.length !== signature.length) return false;
  let result = 0;
  for (let i = 0; i < expectedSig.length; i++) {
    result |= expectedSig.charCodeAt(i) ^ signature.charCodeAt(i);
  }
  return result === 0;
}

function signPayload(payload: string): string {
  const hmac = createHmac('sha256', DISCOURSE_SSO_SECRET);
  hmac.update(payload);
  return hmac.digest('hex');
}

export const GET: APIRoute = async ({ url, redirect }) => {
  const sso = url.searchParams.get('sso');
  const sig = url.searchParams.get('sig');

  // Validate required parameters
  if (!sso || !sig) {
    return new Response('Missing SSO parameters', { status: 400 });
  }

  // Validate configuration
  if (!DISCOURSE_SSO_SECRET || !DISCOURSE_URL) {
    return new Response('SSO not configured', { status: 500 });
  }

  // Verify the signature from Discourse
  if (!verifySignature(sso, sig)) {
    return new Response('Invalid signature', { status: 403 });
  }

  // Decode the payload to extract the nonce
  const decodedPayload = Buffer.from(sso, 'base64').toString('utf-8');
  const params = new URLSearchParams(decodedPayload);
  const nonce = params.get('nonce');

  if (!nonce) {
    return new Response('Missing nonce', { status: 400 });
  }

  // TODO: Check Cognito authentication state
  // For now, redirect to login if not authenticated
  // After Amplify is fully configured, this will:
  // 1. Check the Cognito session (cookie or token)
  // 2. Extract user info (email, username, sub)
  // 3. Build the SSO response payload
  //
  // Example of authenticated flow:
  // const user = await getCurrentUser(); // from Amplify Auth
  // const responsePayload = new URLSearchParams({
  //   nonce,
  //   email: user.email,
  //   external_id: user.userId,
  //   username: user.username ?? user.email.split('@')[0],
  // });
  // const base64Payload = Buffer.from(responsePayload.toString()).toString('base64');
  // const responseSig = signPayload(base64Payload);
  // return redirect(`${DISCOURSE_URL}/session/sso_login?sso=${encodeURIComponent(base64Payload)}&sig=${responseSig}`);

  // Placeholder: Redirect to login with return URL
  const returnUrl = encodeURIComponent(url.toString());
  return redirect(`/de/login/?returnTo=${returnUrl}`);
};
