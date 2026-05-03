#!/usr/bin/env bash

# Check if binary path is provided as an argument
if [[ -z "$1" ]]; then
    echo "Usage: $0 <path_to_binary>"
    exit 1
fi

BINARY="$1"
PASSED=0
FAILED=0

# Toggle for validation tests (true - enable, false - disable)
ENABLE_VALIDATION=true

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if binary exists
if [[ ! -f "$BINARY" ]]; then
    echo -e "${RED}Error: Binary $BINARY not found!${NC}"
    exit 1
fi

# Function to run a single valid test case
run_test() {
    local a=$1
    local b=$2
    local op=$3

    # Pass input to the program (A, B, Operator)
    local raw_output
    raw_output=$(printf "%s\n%s\n%s\n" "$a" "$b" "$op" | "$BINARY" 2>/dev/null)
    
    # Extract the LAST number from program output (supports negative)
    local actual
    actual=$(echo "$raw_output" | grep -oE -- '-?[0-9]+' | tail -n 1)

    # Protection against empty results
    if [[ -z "$actual" ]]; then
        ((FAILED++))
        echo -e "${RED}[FAIL]${NC} $a $op $b | Expected: number, Got: NOTHING/CRASH"
        return
    fi

    # Calculate reference result via bc
    local expected
    expected=$(echo "$a $op $b" | bc)

    # Comparison
    if [[ "$actual" == "$expected" ]]; then
        ((PASSED++))
        # Uncomment below to see passing tests
        # echo -e "${GREEN}[PASS]${NC} $a $op $b = $actual"
    else
        ((FAILED++))
        echo -e "${RED}[FAIL]${NC} $a $op $b | Expected: $expected, Got: $actual"
    fi
}

# Function to verify invalid input (expects "Invalid" in output)
run_invalid_test() {
    local a=$1
    local b=$2
    local op=$3

    local raw_output
    raw_output=$(printf "%s\n%s\n%s\n" "$a" "$b" "$op" | "$BINARY" 2>/dev/null)
    
    # Search for "Invalid" keyword in output
    if echo "$raw_output" | grep -qi "Invalid"; then
        ((PASSED++))
        # Uncomment below to see successful rejections
        # echo -e "${GREEN}[PASS]${NC} Validation rejected: '$a' '$op' '$b'"
    else
        ((FAILED++))
        echo -e "${RED}[FAIL]${NC} Program should have rejected input A='$a', B='$b', OP='$op', but it proceeded!"
    fi
}

echo "=== Running basic and edge cases ==="
# Positive
run_test 10 20 "+"
run_test 100 50 "-"

# Negative
run_test -15 -30 "+"
run_test 10 -5 "-"
run_test -10 5 "-"

# Zeros
run_test 0 0 "+"
run_test 0 5 "-"
run_test 5 0 "+"

# Large numbers
run_test 9999 1 "+"
run_test 10000 20000 "-"

if [[ "$ENABLE_VALIDATION" == true ]]; then
    echo "=== Running input validation tests ==="
    
    # 1. Leading zeros and malformed zeros
    run_invalid_test "00" "5" "+"
    run_invalid_test "01" "5" "+"
    run_invalid_test "000" "5" "+"
    run_invalid_test "-0" "5" "+"
    run_invalid_test "-01" "5" "+"
    run_invalid_test "-001" "5" "+"
    
    # 2. Malformed signs
    run_invalid_test "0-1" "5" "+"
    run_invalid_test "--5" "5" "+"   # Double minus
    run_invalid_test "5-" "5" "+"    # Trailing minus
    run_invalid_test "1-5" "5" "+"   # Middle minus
    run_invalid_test "++5" "5" "+"   # Double plus
    run_invalid_test "+5" "5" "+"    # Leading plus
    run_invalid_test "-" "5" "+"     # Minus only
    run_invalid_test "- 5" "5" "+"   # Space after minus
    
    # 3. Letters and symbols
    run_invalid_test "abc" "5" "+"   
    run_invalid_test "12a3" "5" "+"  
    run_invalid_test "a123" "5" "+"  
    run_invalid_test "123a" "5" "+"  
    run_invalid_test "12.5" "5" "+"  # Float dot
    run_invalid_test "12,5" "5" "+"  # Float comma
    run_invalid_test "!5" "5" "+"    
    run_invalid_test "5!" "5" "+"    
    
    # 4. Spaces and empty input
    run_invalid_test " 5" "5" "+"    # Leading space
    run_invalid_test "5 " "5" "+"    # Trailing space
    run_invalid_test " " "5" "+"     # Only space
    run_invalid_test "" "5" "+"      # Empty
    
    # 5. Multiple numbers per line
    run_invalid_test "5 5" "5" "+"   
    run_invalid_test "5\t5" "5" "+"  
    
    # 6. B operand validation
    run_invalid_test "5" "00" "+"
    run_invalid_test "5" "-0" "+"
    run_invalid_test "5" "--5" "+"
    run_invalid_test "5" "abc" "+"
    
    # 7. Invalid operators
    run_invalid_test "5" "5" "*"
    run_invalid_test "5" "5" "/"
    run_invalid_test "5" "5" "a"
    run_invalid_test "5" "5" "++"
fi

echo "=== Running massive fuzz testing (10000 iterations) ==="
OPERATORS=("+" "-")

for i in {1..10000}; do
    a=$(( RANDOM % 200000 * i - 100000 * i ))
    b=$(( RANDOM % 200000 * i - 100000 * i ))
    op=${OPERATORS[$RANDOM % 2]}

    run_test "$a" "$b" "$op"

    if (( i % 100 == 0 )); then
        echo -n "."
    fi
done
echo ""

# Summary
echo "====================================="
echo "Testing complete!"
echo -e "Passed: ${GREEN}$PASSED${NC}"
if (( FAILED > 0 )); then
    echo -e "Failed: ${RED}$FAILED${NC}"
    exit 1
else
    echo -e "${GREEN}All tests passed successfully!${NC}"
    exit 0
fi