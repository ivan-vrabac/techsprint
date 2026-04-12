#!/bin/bash

if [ -z "$1" ]; then
  echo "Koristenje: ./deploy.sh <putanja_do_csv>"
  exit 1
fi

CSV_FILE="$1"

if [ ! -f "$CSV_FILE" ]; then
  echo "Greska: CSV datoteka '$CSV_FILE' ne postoji."
  exit 1
fi

echo "Citam CSV: $CSV_FILE"

USERS_JSON="["
FIRST=true

while IFS=';' read -r ime prezime rola; do
  # preskoci header
  [[ "$ime" == "ime" ]] && continue
  # preskoci prazne linije
  [[ -z "$ime" ]] && continue

  if [ "$FIRST" = true ]; then
    FIRST=false
  else
    USERS_JSON+=","
  fi

  USERS_JSON+="{\"ime\":\"$ime\",\"prezime\":\"$prezime\",\"rola\":\"$rola\"}"
done < "$CSV_FILE"

USERS_JSON+="]"

echo "Korisnici: $USERS_JSON"

terraform init

terraform apply \
  -var="users=$USERS_JSON" \
  -var="subscription_id=831f5961-09af-4bb2-aad6-c78c5ee44b18" \
  -var="admin_password=TechSprint2026!Az" \
  -auto-approve