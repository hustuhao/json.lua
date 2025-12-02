#!/bin/bash
# Run all test suites for json.lua

echo "========================================"
echo "Running json.lua Test Suites"
echo "========================================"

cd "$(dirname "$0")"

echo ""
echo "1. Running Basic Tests (test.lua)..."
echo "========================================="
lua test.lua

echo ""
echo "2. Running Reliability Tests (test_reliability.lua)..."
echo "========================================="
lua test_reliability.lua

echo ""
echo "3. Running Performance Tests (test_performance.lua)..."
echo "========================================="
lua test_performance.lua

echo ""
echo "========================================"
echo "All test suites completed!"
echo "========================================"
