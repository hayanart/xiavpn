#!/bin/bash

clear

BLUE='\033[0;34m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

CONFIG="/etc/xray/config.json"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "\E[44;1;39m            PERPANJANG AKUN TROJAN           \E[0m"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo -e "${CYAN}📋 Daftar User Trojan:${NC}"
echo ""

users=$(jq -r '.inbounds[] | select(.tag=="trojan-ws-tls") | .settings.clients[].email' $CONFIG)

for user in $users
do
echo -e " - ${GREEN}$user${NC}"
done

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

read -rp "Masukkan username yang ingin diperpanjang: " user

if ! echo "$users" | grep -w "$user" >/dev/null; then
echo -e "${RED}User tidak ditemukan!${NC}"
sleep 2
m-trojan
exit
fi

read -rp "Tambahkan masa aktif (hari): " masaaktif

# Simpan tanggal baru ke database (pola sama seperti renew-ssws):
# hitung dari tanggal lama + hari tambahan, bukan dari hari ini.
DB="/etc/xray/trojan.db"
exp_now=$(awk -v u="$user" '$1==u {print $2}' "$DB" 2>/dev/null)
if [[ -z "$exp_now" ]]; then
    # Belum ada entri db (user lama): hitung dari hari ini, lalu buatkan entri
    uuid=$(jq -r --arg u "$user" '.inbounds[].settings.clients[]? | select(.email==$u) | .password' /etc/xray/config.json | head -n 1)
    exp=$(date -d "$masaaktif days" +"%Y-%m-%d")
    echo "$user $exp $uuid" >> "$DB"
else
    exp_ts=$(date -d "$exp_now" +%s)
    now_ts=$(date +%s)
    remain_days=$(( (exp_ts - now_ts) / 86400 ))
    total_days=$(( remain_days + masaaktif ))
    exp=$(date -d "$total_days days" +"%Y-%m-%d")
    sed -i "s/^$user [^ ]* /$user $exp /" "$DB"
fi

systemctl restart xray

clear
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "\E[44;1;39m            AKUN BERHASIL DIPERPANJANG       \E[0m"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "User      : ${GREEN}$user${NC}"
echo -e "Expired   : ${GREEN}$exp${NC}"
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Hanya kembali ke menu kalau dipanggil dari terminal (hindari hang non-interaktif)
if [ -t 0 ]; then
read -n 1 -s -r -p "Tekan apa saja untuk kembali..."
m-trojan
fi
