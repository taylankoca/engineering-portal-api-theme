#!/bin/bash

# Engineering Portal API test script
# Bu script login yapıp token alır ve projects endpoint'ini test eder

# Renkler
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# API Base URL
API_URL="https://engineering-portal-api.livstag.com"

# Login bilgileri
EMAIL="ornek@sirket.com"
PASSWORD="change-me"

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}  Engineering Portal API Test${NC}"
echo -e "${YELLOW}========================================${NC}\n"

# 1. Login işlemi
echo -e "${YELLOW}🔐 Login yapılıyor...${NC}"
LOGIN_RESPONSE=$(curl -s -X POST "${API_URL}/api/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"${EMAIL}\",\"password\":\"${PASSWORD}\"}")

# Login başarılı mı kontrol et
if echo "$LOGIN_RESPONSE" | grep -q "success"; then
    echo -e "${GREEN}✅ Login başarılı!${NC}\n"
    
    # Token'ı çıkar (jq yoksa sed ile)
    if command -v jq &> /dev/null; then
        TOKEN=$(echo $LOGIN_RESPONSE | jq -r '.access_token')
        USER_NAME=$(echo $LOGIN_RESPONSE | jq -r '.user.first_name + " " + .user.last_name')
        echo -e "${GREEN}👤 Kullanıcı: ${USER_NAME}${NC}"
    else
        TOKEN=$(echo $LOGIN_RESPONSE | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')
        echo -e "${GREEN}👤 Kullanıcı: Login başarılı${NC}"
    fi
    
    echo -e "${GREEN}🔑 Token: ${TOKEN:0:50}...${NC}\n"
else
    echo -e "${RED}❌ Login başarısız!${NC}"
    echo -e "${RED}Response: ${LOGIN_RESPONSE}${NC}"
    exit 1
fi

# 2. Projects endpoint'ini test et
echo -e "${YELLOW}📁 Projects verisi çekiliyor...${NC}"
PROJECTS_RESPONSE=$(curl -s -X GET "${API_URL}/api/projects" \
  -H "Authorization: Bearer ${TOKEN}")

# Projects başarılı mı kontrol et
if echo "$PROJECTS_RESPONSE" | grep -q "success"; then
    echo -e "${GREEN}✅ Projects verisi alındı!${NC}\n"
    
    # jq varsa güzel formatta göster
    if command -v jq &> /dev/null; then
        echo -e "${YELLOW}📊 Proje Listesi:${NC}"
        echo "$PROJECTS_RESPONSE" | jq '.projects[] | {id: .id, name: .name, status: .status, member_count: (.members | length)}'
    else
        echo -e "${YELLOW}📊 Response:${NC}"
        echo "$PROJECTS_RESPONSE" | head -c 500
        echo "..."
    fi
else
    echo -e "${RED}❌ Projects verisi alınamadı!${NC}"
    echo -e "${RED}Response: ${PROJECTS_RESPONSE}${NC}"
    exit 1
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}  Test Tamamlandı! ✅${NC}"
echo -e "${GREEN}========================================${NC}"

