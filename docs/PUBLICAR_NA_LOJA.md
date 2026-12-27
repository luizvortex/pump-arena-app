# Publicar na Google Play

O que já está pronto no projeto e o que só você pode fazer. Regras da loja conferidas em
dezembro de 2026; elas mudam, então vale reler antes de enviar.

## Já está pronto

- `tool/build_loja.sh` gera o arquivo da loja (AAB), **sem** "Entrar sem conta".
- A assinatura lê `android/key.properties`, que o git ignora: a chave nunca vai para o GitHub.
- O app já mira o Android 16 (nível 36), exigido desde 31/08/2026.
- A permissão de microfone foi retirada; o app não grava som.
- Criar a conta mostra que a pessoa aceita os termos e a privacidade, com os dois textos à mão.
- O aviso de convite com o app fechado está programado e desligado, à espera do Firebase.

## Só você pode fazer

1. **Conta na Google Play Console.** Tem taxa de inscrição, paga uma vez. Conta pessoal nova
   precisa de um teste fechado com pelo menos **12 pessoas por 14 dias seguidos** antes de
   publicar para todos.
2. **Domínio e e-mail.** Sem um envio próprio, o código de entrada não chega às pessoas, e a
   versão da loja só entra com e-mail (`supabase/README.md`, item 3).
3. **Textos jurídicos.** Os dois são rascunhos; a lista do que falta está na seção 9.2 de
   `PUMP_ARENA_VISAO_2.md`. A loja pede também a política em um endereço na internet e um
   caminho para apagar a conta fora do app.
4. **Chave de assinatura.** Passo a passo abaixo. Se ela se perder, dá trabalho recuperar:
   guarde uma cópia fora do computador.
5. **Desligar as visitas.** No Supabase, Authentication > Sign In / Providers, desligar "Allow
   anonymous sign-ins" quando os testes acabarem.
6. **Ficha da loja:** descrição, capturas de tela, classificação de idade, declaração de dados
   (contar o ML Kit e, se ligado, o Firebase) e a de app de saúde e condicionamento.

## Criar a chave, uma vez só

No seu computador, dentro da pasta `android`:

```bash
keytool -genkey -v -keystore pump-arena.jks -keyalg RSA -keysize 2048 -validity 10000 -alias pump
```

Depois, crie `android/key.properties` com as senhas que você escolheu:

```
storeFile=pump-arena.jks
storePassword=...
keyAlias=pump
keyPassword=...
```

Não mande esses dois arquivos nem as senhas para ninguém, nem para o Claude.

## Gerar o arquivo da loja

Suba o número depois do `+` em `version:`, no `pubspec.yaml`, a cada envio. Depois:

```bash
./tool/build_loja.sh
```

## Ligar o aviso com o app fechado

O plano grátis do Firebase cobre o envio de avisos.

1. Em <https://console.firebase.google.com>, criar um projeto e adicionar um app Android com o
   nome `com.mpdevelop.pump_arena`.
2. Do arquivo `google-services.json` que ele oferece, copiar quatro valores para um arquivo
   `firebase_app.json` na raiz do projeto. Eles identificam o app e não são segredo:

```json
{
  "FIREBASE_API_KEY": "current_key",
  "FIREBASE_APP_ID": "mobilesdk_app_id",
  "FIREBASE_SENDER_ID": "project_number",
  "FIREBASE_PROJECT_ID": "project_id"
}
```

3. Em Configurações do projeto > Contas de serviço, gerar uma chave privada. **Esta é
   secreta:** colar o conteúdo direto no Supabase, em Edge Functions > Secrets, com o nome
   `FIREBASE_SERVICE_ACCOUNT`, e apagar o arquivo baixado.
4. Gerar o app de novo. Quem abrir a lista de amigos será perguntado sobre as notificações.

## Falta conferir

- O AAB ainda não foi gerado nem instalado: depende da chave.
- O aviso foi testado só com respostas simuladas do Firebase.
- Proteção contra app adulterado (Play Integrity) só pode ser ligada com o app na loja.
