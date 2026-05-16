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
  echo -e "Koristenje: ./deploy.sh <putanja_do_csv> [azure|openstack|all]"
  echo -e "Primjer:    ./deploy.sh users.csv openstack"
  exit 1
fi

CSV_FILE="$1"
TARGET="${2:-azure}"

if [ ! -f "$CSV_FILE" ]; then
  echo -e "${RED}Greska: CSV datoteka '$CSV_FILE' ne postoji.${NC}"
  exit 1
fi

if [[ "$TARGET" != "azure" && "$TARGET" != "openstack" && "$TARGET" != "all" ]]; then
  echo -e "${RED}Greska: Nepoznata platforma '$TARGET'. Dozvoljeno: azure, openstack, all${NC}"
  exit 1
fi

echo -e "${YELLOW}Citam CSV datoteku: $CSV_FILE${NC}"
echo -e "${YELLOW}Platforma: $TARGET${NC}"

USERS_JSON="["
FIRST=true
LINE_NUM=0

while IFS=';' read -r ime prezime rola; do
  LINE_NUM=$((LINE_NUM + 1))

  [[ "$ime" == "ime" ]] && continue
  [[ -z "$ime" ]] && continue

  ime=$(echo "$ime" | tr -d '[:space:]')
  prezime=$(echo "$prezime" | tr -d '[:space:]')
  rola=$(echo "$rola" | tr -d '[:space:]')

  if [[ "$rola" != "developer" && "$rola" != "devops_lead" ]]; then
    echo -e "${RED}Greska: Nepoznata rola '$rola' za korisnika '$ime $prezime'.${NC}"
    exit 1
  fi

  echo -e "  -> Korisnik: ${GREEN}$ime $prezime${NC} | Rola: ${YELLOW}$rola${NC}"

  if [ "$FIRST" = true ]; then FIRST=false; else USERS_JSON+=","; fi
  USERS_JSON+="{\"ime\":\"$ime\",\"prezime\":\"$prezime\",\"rola\":\"$rola\"}"

done < "$CSV_FILE"

USERS_JSON+="]"

if [ "$USERS_JSON" = "[]" ]; then
  echo -e "${RED}Greska: CSV datoteka ne sadrzi korisnike.${NC}"
  exit 1
fi

# SSH public key za OpenStack
OS_SSH_KEY=""
if [[ "$TARGET" == "openstack" || "$TARGET" == "all" ]]; then
  KEY_FILE="${OS_SSH_KEY_FILE:-$HOME/.ssh/id_ed25519.pub}"
  if [ -f "$KEY_FILE" ]; then
    OS_SSH_KEY=$(cat "$KEY_FILE")
    echo -e "${GREEN}SSH key ucitan: $KEY_FILE${NC}"
  else
    echo -e "${RED}Greska: SSH public key nije pronaden: $KEY_FILE${NC}"
    echo -e "Postavi OS_SSH_KEY_FILE varijablu ili generiraj kljuc: ssh-keygen -t ed25519"
    exit 1
  fi
fi

deploy_azure() {
  echo -e "\n${YELLOW}[AZURE] Pokrechem Terraform init...${NC}"
  terraform init -upgrade

  echo -e "${YELLOW}[AZURE] Pokrechem Terraform plan...${NC}"
  terraform plan \
    -var="users=$USERS_JSON" \
    -var="subscription_id=831f5961-09af-4bb2-aad6-c78c5ee44b18" \
    -var="admin_password=TechSprint2026!Az" \
    -var="deploy_openstack=false" \
    -target=module.jumphost \
    -target=module.developer \
    -target=module.devops_lead \
    -out=tfplan_azure

  echo -e "${YELLOW}[AZURE] Pokrechem Terraform apply...${NC}"
  terraform apply tfplan_azure
}

deploy_openstack() {
  echo -e "\n${YELLOW}[OPENSTACK] Pokrechem Terraform init...${NC}"
  terraform init -upgrade

  echo -e "${YELLOW}[OPENSTACK] Pokrechem Terraform plan...${NC}"
  terraform plan \
    -var="users=$USERS_JSON" \
    -var="subscription_id=831f5961-09af-4bb2-aad6-c78c5ee44b18" \
    -var="admin_password=TechSprint2026!Az" \
    -var="deploy_openstack=true" \
    -var="os_ssh_public_key=$OS_SSH_KEY" \
    -target=module.os_jumphost \
    -target=module.os_developer \
    -target=module.os_devops_lead \
    -out=tfplan_openstack

  echo -e "${YELLOW}[OPENSTACK] Pokrechem Terraform apply...${NC}"
  terraform apply tfplan_openstack
}

case "$TARGET" in
  azure)
    deploy_azure
    ;;
  openstack)
    deploy_openstack
    ;;
  all)
    deploy_azure
    deploy_openstack
    ;;
esac

echo ""
echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}  Deployment uspjesno zavrsen!        ${NC}"
echo -e "${GREEN}======================================${NC}"
echo ""
echo -e "${YELLOW}Outputi:${NC}"
terraform output
