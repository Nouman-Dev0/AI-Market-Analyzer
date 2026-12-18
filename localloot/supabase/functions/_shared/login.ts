/** Firebase logins and error answers, shared by all functions. */
import { type JWTVerifyGetKey, jwtVerify } from "jose";

export interface Login {
  uid: string;
  emailVerified: boolean;
  token: string;
}

/** Answered as { "reason": "..." }, which the app turns into a sentence. */
export class Refused extends Error {
  constructor(readonly status: number, readonly reason: string) {
    super(reason);
  }
}

/** Answers with JSON. Unexpected errors are logged and their details hidden. */
export async function answer(work: () => Promise<unknown>): Promise<Response> {
  try {
    return Response.json(await work());
  } catch (error) {
    if (error instanceof Refused) {
      return Response.json({ reason: error.reason }, { status: error.status });
    }
    console.error("Request failed", error);
    return Response.json({ reason: "server-error" }, { status: 500 });
  }
}

/** https://firebase.google.com/docs/auth/admin/verify-id-tokens */
export async function readLogin(
  request: Request,
  projectId: string,
  keys: JWTVerifyGetKey,
): Promise<Login> {
  const token = request.headers.get("authorization")?.match(/^Bearer (.+)$/i)?.[1];
  if (!token) throw new Refused(401, "signed-out");
  try {
    const { payload } = await jwtVerify(token, keys, {
      algorithms: ["RS256"],
      issuer: `https://securetoken.google.com/${projectId}`,
      audience: projectId,
      requiredClaims: ["sub", "exp", "iat"],
    });
    if (!isId(payload.sub)) throw new Refused(401, "signed-out");
    return { uid: payload.sub, emailVerified: payload.email_verified === true, token };
  } catch (error) {
    // Only a bad token means signed out. Not being able to load Google's keys
    // is our problem, and telling people to log in again would not help.
    const code = (error as { code?: unknown }).code;
    if (typeof code === "string" && /^ERR_(JWT|JWS|JWKS_NO_MATCHING_KEY|JOSE_ALG)/.test(code)) {
      throw new Refused(401, "signed-out");
    }
    throw error;
  }
}

export function isId(value: unknown): value is string {
  return typeof value === "string" && /^[A-Za-z0-9_-]{1,128}$/.test(value);
}
