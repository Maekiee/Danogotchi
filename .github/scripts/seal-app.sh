#!/usr/bin/env bash
# 앱을 암호화해 묶거나(seal) 푼다(open), 저장소가 공개라 artifact를 누구나 받을 수 있고 앱 안에 개발용 키가 있음
# 사용: APP_SECRETS=... seal-app.sh seal <앱.app> <파일> | seal-app.sh open <파일> <폴더>
set -euo pipefail
# 비어 있으면 누구나 아는 암호가 되므로 멈춤
: "${APP_SECRETS:?APP_SECRETS가 비어 있습니다}"
# 러너 이미지마다 Homebrew openssl 버전이 달라 macOS 기본 것을 씀
openssl=/usr/bin/openssl
# 암호는 파이프로만 넘겨 명령 인자·파일·로그에 남기지 않음, printf는 bash 내장이라 프로세스 목록에도 없음
passphrase() { printf 'launch-check:%s' "$APP_SECRETS" | "$openssl" dgst -sha256 -r | cut -d' ' -f1; }
cipher=(enc -aes-256-cbc -pbkdf2 -iter 100000 -md sha256)

case $1 in
  seal) tar czf - -C "$(dirname "$2")" "$(basename "$2")" | "$openssl" "${cipher[@]}" -salt -pass file:<(passphrase) -out "$3" ;;
  open) mkdir -p "$3" && "$openssl" "${cipher[@]}" -d -pass file:<(passphrase) -in "$2" | tar xzf - -C "$3" ;;
  *) echo "::error::알 수 없는 명령: $1"; exit 1 ;;
esac
