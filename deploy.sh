#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}  TechSprint Infrastructure Deployer  ${NC}"
echo -e "${GREEN}======================================${NC}"

if [ -z "$1" ]; then
  echo -e "${RED}Greska: Nije navedena putanja do CSV datoteke.${NC}"
  echo -e "Koristenje: ./deploy.sh <putanja_do_csv>"
  echo -e "Primjer:    ./deploy.sh users.csv"
  exit 1
fi

CSV_FILE="$1"

if [ ! -f "$CSV_FILE" ]; then
  echo -e "${RED}Greska: CSV datoteka '$CSV_FILE' ne postoji.${NC}"
  exit 1
fi

echo -e "${YELLOW}Citam CSV datoteku: $CSV_FILE${NC}"

USERS_JSON="["
FIRST=true
LINE_NUM=0

while IFS=';' read -r ime prezime rola; do
  LINE_NUM=$((LINE_NUM + 1))

  # Preskoci header redak
  [[ "$ime" == "ime" ]] && continue

  # Preskoci prazne linije
  [[ -z "$ime" ]] && continue

  # Makni whitespace
  ime=$(echo "$ime" | tr -d '[:space:]')
  prezime=$(echo "$prezime" | tr -d '[:space:]')
  rola=$(echo "$rola" | tr -d '[:space:]')

  # Validacija role
  if [[ "$rola" != "developer" && "$rola" != "devops_lead" ]]; then
    echo -e "${RED}Greska: Nepoznata rola '$rola' za korisnika '$ime $prezime'. Dozvoljeno: developer, devops_lead${NC}"
    exit 1
  fi

  echo -e "  -> Korisnik: ${GREEN}$ime $prezime${NC} | Rola: ${YELLOW}$rola${NC}"

  if [ "$FIRST" = true ]; then
    FIRST=false
  else
    USERS_JSON+=","
  fi

  USERS_JSON+="{\"ime\":\"$ime\",\"prezime\":\"$prezime\",\"rola\":\"$rola\"}"

done < "$CSV_FILE"

USERS_JSON+="]"

# Provjeri je li lista prazna
if [ "$USERS_JSON" = "[]" ]; then
  echo -e "${RED}Greska: CSV datoteka ne sadrzi korisnike.${NC}"
  exit 1
fi

echo ""
echo -e "${YELLOW}Pokrechem Terraform init...${NC}"
terraform init -upgrade

echo ""
echo -e "${YELLOW}Pokrechem Terraform plan...${NC}"
terraform plan \
  -var="users=$USERS_JSON" \
  -var="subscription_id=831f5961-09af-4bb2-aad6-c78c5ee44b18" \
  -var="admin_password=TechSprint2026!Az" \
  -out=tfplan

echo ""
echo -e "${YELLOW}Pokrechem Terraform apply...${NC}"
terraform apply tfplan

echo ""
echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}  Deployment uspjesno zavrsen!        ${NC}"
echo -e "${GREEN}======================================${NC}"
echo ""
echo -e "${YELLOW}Outputi:${NC}"
terraform output
