// node --experimental-strip-types --test supabase/tests/avisa_convite_test.mjs
import assert from "node:assert/strict";
import { createVerify, generateKeyPairSync } from "node:crypto";
import test from "node:test";
import { handle } from "../functions/avisa-convite/index.ts";

// Uma chave só deste teste, criada na hora.
const { privateKey, publicKey } = generateKeyPairSync("rsa", {
  modulusLength: 2048,
  privateKeyEncoding: { type: "pkcs8", format: "pem" },
  publicKeyEncoding: { type: "spki", format: "pem" },
});
const env = {
  SUPABASE_URL: "https://banco.teste",
  SUPABASE_SERVICE_ROLE_KEY: "servidor",
  FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
    project_id: "arena",
    client_email: "aviso@arena.teste",
    private_key: privateKey,
  }),
};
const request = () =>
  new Request("https://banco.teste/functions/v1/avisa-convite", {
    method: "POST",
    headers: { authorization: "Bearer pessoa" },
  });

function world({ signedIn = true, due = [], push = () => 200 } = {}) {
  const asked = [];
  const ask = async (url, options = {}) => {
    asked.push({ url: String(url), options });
    const path = String(url);
    if (path.endsWith("/auth/v1/user")) {
      return signedIn
        ? Response.json({ id: "eu" })
        : new Response(null, { status: 401 });
    }
    if (path.endsWith("/push_claim")) return Response.json(due);
    if (path.endsWith("/push_forget")) return new Response(null, { status: 204 });
    if (path.includes("oauth2")) return Response.json({ access_token: "passe" });
    return Response.json({}, { status: push(JSON.parse(options.body)) });
  };
  return { asked, ask };
}

test("sem sessão não faz nada", async () => {
  const { asked, ask } = world({ signedIn: false });
  assert.equal((await handle(request(), (n) => env[n], ask)).status, 401);
  assert.equal(asked.length, 1);
});

test("sem o Firebase responde que está desligada", async () => {
  const { asked, ask } = world();
  const reply = await handle(
    request(),
    (n) => n.startsWith("FIREBASE") ? undefined : env[n],
    ask,
  );
  assert.deepEqual(await reply.json(), { off: true, sent: 0 });
  assert.equal(asked.length, 1);
});

test("avisa os convidados e esquece o celular que não existe mais", async () => {
  const { asked, ask } = world({
    due: [
      { token: "bom", size: 4, exercise: "squat", name: "Kai" },
      { token: "velho", size: 2, exercise: "pushUp", name: null },
    ],
    push: ({ message }) => message.fid === "bom" ? 200 : 404,
  });
  const reply = await handle(request(), (n) => env[n], ask);
  assert.deepEqual(await reply.json(), { sent: 1 });
  // Pergunta ao banco pela pessoa da sessão, e não por quem o pedido disser.
  const claim = asked.find(({ url }) => url.endsWith("/push_claim"));
  assert.deepEqual(JSON.parse(claim.options.body), { who: "eu" });

  const pushes = asked.filter(({ url }) => url.includes("fcm.googleapis"));
  assert.ok(pushes[0].url.includes("/projects/arena/"));
  assert.equal(pushes[0].options.headers.authorization, "Bearer passe");
  assert.deepEqual(
    pushes.map(({ options }) => JSON.parse(options.body).message.notification.body),
    [
      "Kai chamou você para um 2x2 de agachamento.",
      "Um amigo chamou você para um 1x1 de flexão.",
    ],
  );
  const gone = asked.filter(({ url }) => url.endsWith("/push_forget"));
  assert.deepEqual(gone.map(({ options }) => JSON.parse(options.body)), [
    { token: "velho" },
  ]);

  // A assinatura confere com a chave da conta.
  const grant = asked.find(({ url }) => url.includes("oauth2")).options.body;
  const [head, body, signature] = grant.get("assertion").split(".");
  const verify = createVerify("RSA-SHA256").update(`${head}.${body}`);
  assert.ok(verify.verify(publicKey, signature, "base64url"));
  const claims = JSON.parse(Buffer.from(body, "base64url"));
  assert.equal(claims.iss, "aviso@arena.teste");
});

test("ninguém para avisar: não fala com o Google", async () => {
  const { asked, ask } = world();
  const reply = await handle(request(), (n) => env[n], ask);
  assert.deepEqual(await reply.json(), { sent: 0 });
  assert.ok(!asked.some(({ url }) => url.includes("google")));
});
