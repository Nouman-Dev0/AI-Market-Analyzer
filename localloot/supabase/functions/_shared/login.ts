/** Firebase logins and error answers, shared by all functions. */
import { type JWTVerifyGetKey, jwtVerify } from "jose"; // Imports JWTVerifyGetKey, jwtVerify from jose

export interface Login { // The shape of login
  uid: string; // The id of the person
  emailVerified: boolean; // Whether the email is verified
  token: string; // The login itself
}

/** Answered as { "reason": "..." }, which the app turns into a sentence. */
export class Refused extends Error { // An error that is told to the app
  constructor(readonly status: number, readonly reason: string) { // Needs an HTTP number and a reason
    super(reason); // The text of the error
  }
}

/** Answers with JSON. Unexpected errors are logged and their details hidden. */
export async function answer(work: () => Promise<unknown>): Promise<Response> { // Runs the work and always gives an answer
  try { // Try this; errors are handled below
    return Response.json(await work()); // Sends the result as JSON
  } catch (error) { // If anything goes wrong
    if (error instanceof Refused) { // When the request was refused
      return Response.json({ reason: error.reason }, { status: error.status }); // Sends the reason
    }
    console.error("Request failed", error); // Writes unknown problems to the log
    return Response.json({ reason: "server-error" }, { status: 500 }); // Says only that the server had a problem
  }
}

/** https://firebase.google.com/docs/auth/admin/verify-id-tokens */
export async function readLogin( // Checks who sends the request
  request: Request, // The request
  projectId: string, // The Firebase project
  keys: JWTVerifyGetKey, // Google's public keys
): Promise<Login> { // Returns the person
  const token = request.headers.get("authorization")?.match(/^Bearer (.+)$/i)?.[1]; // Takes the login from the request
  if (!token) throw new Refused(401, "signed-out"); // Refuses the request in this case: signed out (HTTP 401)
  try { // Try this; errors are handled below
    const { payload } = await jwtVerify(token, keys, { // Checks that the login is real
      algorithms: ["RS256"], // Only this kind of signature
      issuer: `https://securetoken.google.com/${projectId}`, // It must come from Firebase
      audience: projectId, // and be made for this project
      requiredClaims: ["sub", "exp", "iat"], // These facts must be in it
    });
    if (!isId(payload.sub)) throw new Refused(401, "signed-out"); // Refuses the request in this case: signed out (HTTP 401)
    return { uid: payload.sub, emailVerified: payload.email_verified === true, token }; // Returns the person
  } catch (error) { // If anything goes wrong
    // Only a bad token means signed out. Not being able to load Google's keys
    // is our problem, and telling people to log in again would not help.
    const code = (error as { code?: unknown }).code; // The code of the error
    if (typeof code === "string" && /^ERR_(JWT|JWS|JWKS_NO_MATCHING_KEY|JOSE_ALG)/.test(code)) { // When the login is wrong or too old
      throw new Refused(401, "signed-out"); // Refuses the request: signed out (HTTP 401)
    }
    throw error; // Passes on other problems
  }
}

export function isId(value: unknown): value is string { // Checks whether a value is a valid id
  return typeof value === "string" && /^[A-Za-z0-9_-]{1,128}$/.test(value); // Letters, digits, dash and underscore only
}
