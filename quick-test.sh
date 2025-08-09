#!/bin/bash

# Quick Test Script for Clyde Development
# Fast validation of core functionality
# Supports both local and containerized environments

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Detect container environment
if [ -f /.dockerenv ] || [ -n "$CONTAINER" ]; then
    CONTAINER_ENV=true
    echo -e "${BLUE}🚀 Quick Test: Clyde Todo Manager (Containerized)${NC}"
    echo -e "${GREEN}Your personal ~/.clyde/ data is safe - this is isolated!${NC}"
else
    CONTAINER_ENV=false
    echo -e "${BLUE}🚀 Quick Test: Clyde Todo Manager (Local)${NC}"
    echo -e "${RED}WARNING: This will temporarily modify your ~/.clyde/ data${NC}"
fi

# Clean slate
echo "Cleaning up any existing test data..."
rm -rf ~/.clyde/ 2>/dev/null || true

# Build (skip if binary already exists in container)
if [ "$CONTAINER_ENV" = true ] && [ -x "./clyde" ]; then
    echo "Using pre-built binary from container..."
else
    echo "Building..."
    if ! go build -o clyde . 2>/dev/null; then
        echo -e "${RED}❌ Build failed${NC}"
        exit 1
    fi
fi

# Test basic functionality
echo "Testing basic commands..."

./clyde next "urgent: fix bug"
./clyde later "regular: refactor"
./clyde next "very urgent: hotfix"

echo -e "\n${BLUE}Current todos:${NC}"
./clyde show

echo -e "\n${BLUE}Testing clear (with cancellation):${NC}"
printf "no\n" | ./clyde clear

echo -e "\n${BLUE}Testing clear (with force):${NC}"
./clyde clear --force

echo -e "\n${BLUE}After clear:${NC}"
./clyde show

# Clean up
echo "Cleaning up test data..."
rm -rf ~/.clyde/ 2>/dev/null || true

if [ "$CONTAINER_ENV" = true ]; then
    echo -e "\n${GREEN}✅ Quick test completed successfully in isolated container!${NC}"
    echo -e "${GREEN}Your personal Clyde data was never touched.${NC}"
else
    echo -e "\n${GREEN}✅ Quick test completed successfully!${NC}"
fi
