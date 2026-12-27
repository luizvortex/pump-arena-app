#!/usr/bin/env bash
# Gera o arquivo da loja (AAB): assinado, sem "Entrar sem conta" e sem nada de
# teste. Rodar no computador onde está a chave. Ver docs/PUBLICAR_NA_LOJA.md.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f android/key.properties ]; then
  echo "Falta android/key.properties: sem a chave, a loja recusa o arquivo." >&2
  exit 1
fi

# Endereço e chave pública, iguais aos do ci.yml. Nunca a chave secreta.
defines=(
  --dart-define=SUPABASE_URL=https://iazrqvlpixvisfmkyesj.supabase.co
  --dart-define=SUPABASE_KEY=sb_publishable_DhB9IGcmCLrNiEOpBgimOA_Gd2gzeBe
)
if [ -f firebase_app.json ]; then
  defines+=(--dart-define-from-file=firebase_app.json)
else
  echo "Sem firebase_app.json: o aviso com o app fechado fica desligado."
fi

flutter build appbundle --release "${defines[@]}"
echo "Pronto: build/app/outputs/bundle/release/app-release.aab"
