# Conta no Supabase

A conta só aparece no app quando ele é compilado com o endereço e a chave **pública** do
projeto. Sem isso, o app segue funcionando só no aparelho.

1. Aplicar `migrations/` no projeto. O teste das regras é `tests/conta_test.sql`.
2. Em Authentication, no modelo dos e-mails "Magic Link" e "Confirm signup", mostrar o
   código com `{{ .Token }}`; o app não usa o link. O código tem 6 números.
3. Configurar um envio de e-mail próprio (SMTP): o do Supabase é só para testes.
4. Compilar com:

```
flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
```

Nunca usar no app a chave secreta (`service_role`).
