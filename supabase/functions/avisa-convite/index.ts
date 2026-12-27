// Avisa pelo Firebase os amigos convidados que estão com o app fechado.
//
// Quem chama é o app de quem convidou, logo depois do convite, com a própria
// sessão. O banco decide quem avisar (push_claim), então chamar à toa não
// manda nada. Precisa do segredo FIREBASE_SERVICE_ACCOUNT, com o JSON da conta
// de serviço do Firebase; sem ele, a função responde que está desligada.

type Account = { project_id: string; client_email: string; private_key: string };
type Due = { token: string; size: number; exercise: string; name: string | null };

const moves: Record<string, string> = {
  pushUp: "flexão",
  sitUp: "abdominal",
  squat: "agachamento",
};

export function message(due: Due, project: string) {
  const mode = due.size === 4 ? "2x2" : "1x1";
  return {
    url: `https://fcm.googleapis.com/v1/projects/${project}/messages:send`,
    body: {
      message: {
        // O endereço que o app guardou é o identificador da instalação.
        fid: due.token,
        notification: {
          title: "Convite para a Arena",
          body: `${due.name || "Um amigo"} chamou você para um ${mode} de ${
            moves[due.exercise] ?? "treino"
          }.`,
        },
        android: {
          priority: "HIGH",
          // Depois disso a sala já não espera mais.
          ttl: "180s",
          notification: {
            channel_id: "convites",
            icon: "ic_reminder",
            // Um convite novo toma o lugar do anterior.
            tag: "convite",
          },
        },
      },
    },
  };
}

const base64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");

/** O pedido de acesso que o Google espera, assinado com a chave da conta. */
export async function assertion(account: Account, seconds: number) {
  const encode = (value: unknown) =>
    base64url(new TextEncoder().encode(JSON.stringify(value)));
  const unsigned = `${encode({ alg: "RS256", typ: "JWT" })}.${
    encode({
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: seconds,
      exp: seconds + 3600,
    })
  }`;
  const der = Uint8Array.from(
    atob(account.private_key.replace(/-----[^-]+-----|\s/g, "")),
    (letter) => letter.charCodeAt(0),
  );
  const algorithm = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
  const key = await crypto.subtle.importKey("pkcs8", der, algorithm, false, [
    "sign",
  ]);
  const signature = await crypto.subtle.sign(
    algorithm,
    key,
    new TextEncoder().encode(unsigned),
  );
  return `${unsigned}.${base64url(new Uint8Array(signature))}`;
}

export async function handle(
  request: Request,
  env: (name: string) => string | undefined,
  ask: typeof fetch = fetch,
): Promise<Response> {
  if (request.method !== "POST") return new Response(null, { status: 405 });
  const url = env("SUPABASE_URL")!;
  const server = env("SUPABASE_SERVICE_ROLE_KEY")!;

  const who = await ask(`${url}/auth/v1/user`, {
    headers: {
      apikey: server,
      authorization: request.headers.get("authorization") ?? "",
    },
  });
  if (!who.ok) return Response.json({ error: "sem conta" }, { status: 401 });
  const { id } = await who.json();

  const secret = env("FIREBASE_SERVICE_ACCOUNT");
  if (!secret) return Response.json({ off: true, sent: 0 });
  const account: Account = JSON.parse(secret);

  const rpc = (name: string, params: unknown) =>
    ask(`${url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: server,
        authorization: `Bearer ${server}`,
        "content-type": "application/json",
      },
      body: JSON.stringify(params),
    });

  const claimed = await rpc("push_claim", { who: id });
  if (!claimed.ok) {
    console.error("push_claim", claimed.status);
    return Response.json({ error: "banco" }, { status: 502 });
  }
  const due: Due[] = await claimed.json();
  if (due.length === 0) return Response.json({ sent: 0 });

  const granted = await ask("https://oauth2.googleapis.com/token", {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: await assertion(account, Math.floor(Date.now() / 1000)),
    }),
  });
  if (!granted.ok) {
    console.error("acesso ao Firebase", granted.status);
    return Response.json({ error: "firebase" }, { status: 502 });
  }
  const { access_token } = await granted.json();

  const sent = await Promise.all(due.map(async (one) => {
    const { url, body } = message(one, account.project_id);
    const reply = await ask(url, {
      method: "POST",
      headers: {
        authorization: `Bearer ${access_token}`,
        "content-type": "application/json",
      },
      body: JSON.stringify(body),
    });
    if (reply.ok) return true;
    // O app saiu deste celular.
    if (reply.status === 404) await rpc("push_forget", { token: one.token });
    else console.error("envio", reply.status);
    return false;
  }));
  return Response.json({ sent: sent.filter(Boolean).length });
}

// Fora do Supabase (nos testes) ninguém fica escutando.
// deno-lint-ignore no-explicit-any
const deno = (globalThis as any).Deno;
if (deno?.serve) {
  deno.serve((request: Request) =>
    handle(request, (name) => deno.env.get(name))
  );
}
