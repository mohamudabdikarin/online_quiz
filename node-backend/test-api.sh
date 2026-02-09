#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Testing Quiz App API ===${NC}\n"

# Base URL (change this to your deployed URL)
BASE_URL="http://localhost:5000"

echo -e "${GREEN}1. Testing root endpoint...${NC}"
curl -s $BASE_URL | jq '.'
echo -e "\n"

echo -e "${GREEN}2. Testing user registration...${NC}"
curl -s -X POST $BASE_URL/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Student",
    "email": "student@test.com",
    "password": "password123",
    "role": "student"
  }' | jq '.'
echo -e "\n"

echo -e "${GREEN}3. Testing user login...${NC}"
LOGIN_RESPONSE=$(curl -s -X POST $BASE_URL/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "student@test.com",
    "password": "password123"
  }')
echo $LOGIN_RESPONSE | jq '.'

# Extract token
TOKEN=$(echo $LOGIN_RESPONSE | jq -r '.token')
echo -e "\n${BLUE}Token: $TOKEN${NC}\n"

if [ "$TOKEN" != "null" ] && [ -n "$TOKEN" ]; then
  echo -e "${GREEN}4. Testing authenticated endpoint...${NC}"
  curl -s $BASE_URL/api/student/profile \
    -H "Authorization: Bearer $TOKEN" | jq '.'
  echo -e "\n"
else
  echo -e "${RED}Login failed - cannot test authenticated endpoints${NC}\n"
fi

echo -e "${BLUE}=== API Test Complete ===${NC}"
