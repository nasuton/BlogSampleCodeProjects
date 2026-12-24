#!/bin/bash
# Windows への登録は手動。localhost の署名元の公開証明書だけを出力する。
set -euo pipefail

npx heft trust-dev-cert

CERT_DIR="${HOME}/.rushstack"
CA_PEM="${CERT_DIR}/rushstack-ca.pem"
SERVER_PEM="${CERT_DIR}/rushstack-serve.pem"
OUT_DIR="/usr/app/spfx/certs"
OUT_CERT="${OUT_DIR}/rushstack-ca.cer"

if [[ ! -s "${CA_PEM}" || ! -s "${SERVER_PEM}" ]]; then
  echo "${CERT_DIR} に rushstack-ca.pem と rushstack-serve.pem の両方が必要です。" >&2
  exit 1
fi

# サーバー証明書や別プロジェクトの CA を誤って案内しないようにする。
if ! openssl x509 -in "${CA_PEM}" -noout -ext basicConstraints | grep -q 'CA:TRUE'; then
  echo "ルート CA 証明書を確認できません: ${CA_PEM}" >&2
  exit 1
fi
openssl verify -CAfile "${CA_PEM}" -no-CApath -no-CAstore -check_ss_sig \
  -purpose sslserver -verify_hostname localhost "${SERVER_PEM}"

mkdir -p "${OUT_DIR}"
openssl x509 -in "${CA_PEM}" -outform DER -out "${OUT_CERT}"
echo "開発用ルート CA 証明書を ${OUT_CERT} に出力しました。"
echo "SHA-256 を Windows の Get-FileHash .\certs\rushstack-ca.cer と照合してください。"
sha256sum "${OUT_CERT}"
echo "この CA を信頼する場合のみ、Windows の「現在のユーザー」→「信頼されたルート証明機関」へ手動で登録してください。"
