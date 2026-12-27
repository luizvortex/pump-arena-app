# Conta no Supabase

A conta só aparece no app quando ele é compilado com o endereço e a chave **pública** do
projeto. Sem isso, o app segue funcionando só no aparelho.

1. Aplicar `migrations/` no projeto, em ordem: `conta` guarda o progresso, `duelos` faz o
   duelo ao vivo; `ranqueada` e `ranqueada_modos` cuidam de runas, fôlego e prêmios; `cla`,
   dos clãs; `correcoes`, de acertos nos duelos. Os testes das regras são os de `tests/`,
   sempre em um Postgres vazio. `amigos` cuida de amigos e salas de 1x1 e 2x2; `guerra`, das
   guerras de clãs; `busca`, do 2x2 com desconhecidos; `temporadas`, da classificação do mês;
   `avisos`, do aviso de convite com o app fechado, que precisa também da função
   `functions/avisa-convite` e do segredo `FIREBASE_SERVICE_ACCOUNT` (`docs/PUBLICAR_NA_LOJA.md`).
2. Em Authentication, no modelo dos e-mails "Magic Link" e "Confirm signup", mostrar o
   código com `{{ .Token }}`; o app não usa o link. O código tem 6 números.
3. Configurar um envio de e-mail próprio (SMTP): o do Supabase é só para testes.
4. Compilar com os valores do projeto, que o `ci.yml` já passa para o APK:

```
flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
```

5. Só para testes: `--dart-define=GUEST_ACCOUNTS=true` mostra o botão "Entrar sem conta", e o
   projeto precisa de "Allow anonymous sign-ins" ligado em Authentication > Sign In /
   Providers. O APK do `ci.yml` é de teste e já usa; na versão da loja, deixar os dois
   desligados.

Nunca usar no app a chave secreta (`service_role`).
