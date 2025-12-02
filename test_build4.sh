#!/bin/bash

# Test script for build4 tool

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test counters
TESTS_PASSED=0
TESTS_FAILED=0
TOTAL_TESTS=0
FAILED_TEST_NUMS=()

# Paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD4_SCRIPT="$SCRIPT_DIR/build4"
TEST_DIR="$SCRIPT_DIR/test_workspace"
TEST_OUTPUT_DIR="$TEST_DIR/test_output"

# Options
TEST_NUMBER=""
RETRY_FAILED=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -i|--index)
            TEST_NUMBER="$2"
            shift 2
            ;;
        -r|--retry)
            RETRY_FAILED=true
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  -i, --index NUMBER    Run specific test by number"
            echo "  -r, --retry           Retry failed tests after running all"
            echo "  -h, --help            Show this help"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

# Cleanup function
cleanup() {
    echo -e "${YELLOW}Cleaning up test environment...${NC}"
    rm -rf "$TEST_DIR"
    docker ps -a --filter "name=build4-test" --format "{{.Names}}" | xargs -r docker rm -f 2>/dev/null || true
}

trap cleanup EXIT

# Test function
run_test() {
    local test_num="$1"
    local test_name="$2"
    local test_cmd="$3"
    local expected_exit="${4:-0}"
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    echo -e "${BLUE}Test $test_num: $test_name${NC}"
    
    if eval "$test_cmd" > /tmp/build4_test_output.log 2>&1; then
        ACTUAL_EXIT=0
    else
        ACTUAL_EXIT=$?
    fi
    
    if [ "$ACTUAL_EXIT" -eq "$expected_exit" ]; then
        echo -e "${GREEN}  ✓ PASSED${NC}"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}  ✗ FAILED (expected exit $expected_exit, got $ACTUAL_EXIT)${NC}"
        echo -e "${YELLOW}  Output:${NC}"
        cat /tmp/build4_test_output.log | sed 's/^/    /'
        TESTS_FAILED=$((TESTS_FAILED + 1))
        FAILED_TEST_NUMS+=("$test_num")
        return 1
    fi
}

# Setup test environment
setup_test_env() {
    echo -e "${YELLOW}Setting up test environment...${NC}"
    mkdir -p "$TEST_DIR"
    cd "$TEST_DIR"
    
    # Create a simple test project
    cat > Makefile << 'EOF'
all:
	echo "Building test app" > test_app.txt
	echo "Version 1.0" >> test_app.txt

install:
	mkdir -p bin
	cp test_app.txt bin/test_app.txt
EOF
    
    chmod +x "$BUILD4_SCRIPT"
}

# Define all tests
define_tests() {
    # Test definitions: test_num, test_name, test_cmd, expected_exit
    # Using @@@ as delimiter to avoid conflicts with shell commands
    TEST_DEFS=(
        "1@@@Help output@@@$BUILD4_SCRIPT --help | grep -q 'Usage: build4'@@@0"
        "2@@@Missing target error@@@$BUILD4_SCRIPT echo test@@@1"
        "3@@@Missing build command error@@@$BUILD4_SCRIPT -t alpine:3.12@@@1"
        "4@@@Unknown option error@@@$BUILD4_SCRIPT -x invalid@@@1"
        "5@@@Basic build with simple command@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 echo 'Hello from Docker'@@@0"
        "6@@@Build with Makefile and copy output@@@cd $TEST_DIR && printf '#!/bin/sh\napk update && apk add --no-cache make\n' > setup_alpine_test.sh && chmod +x setup_alpine_test.sh && $BUILD4_SCRIPT -t alpine:3.12 -p setup_alpine_test.sh -i test_app.txt make && test -f build4/alpine-3.12/test_app.txt@@@0"
        "7@@@Copy multiple image files@@@cd $TEST_DIR && printf '#!/bin/sh\napk update && apk add --no-cache make\n' > setup_alpine_test2.sh && chmod +x setup_alpine_test2.sh && $BUILD4_SCRIPT -t alpine:3.12 -p setup_alpine_test2.sh -i test_app.txt -i Makefile make && test -f build4/alpine-3.12/test_app.txt && test -f build4/alpine-3.12/Makefile@@@0"
        "8@@@Custom output directory@@@cd $TEST_DIR && printf '#!/bin/sh\napk update && apk add --no-cache make\n' > setup_alpine_test3.sh && chmod +x setup_alpine_test3.sh && $BUILD4_SCRIPT -t alpine:3.12 -p setup_alpine_test3.sh -o $TEST_OUTPUT_DIR -i test_app.txt make && test -f $TEST_OUTPUT_DIR/test_app.txt@@@0"
        "9@@@Pre-script execution@@@cd $TEST_DIR && printf '#!/bin/sh\necho \"Pre-script executed\" > prescript_output.txt\n' > prescript.sh && chmod +x prescript.sh && $BUILD4_SCRIPT -t alpine:3.12 -p prescript.sh -i prescript_output.txt echo 'test' && test -f build4/alpine-3.12/prescript_output.txt && grep -q 'Pre-script executed' build4/alpine-3.12/prescript_output.txt@@@0"
        "10@@@Pre-script with build command@@@cd $TEST_DIR && printf '#!/bin/sh\necho \"Setting up...\"\napk update && apk add --no-cache make\n' > setup.sh && chmod +x setup.sh && $BUILD4_SCRIPT -t alpine:3.12 -p setup.sh -i test_app.txt make && test -f build4/alpine-3.12/test_app.txt@@@0"
        "11@@@Custom workdir@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -w /custom -i test_app.txt -- sh -c 'cd /custom && echo test > test_app.txt' && test -f build4/alpine-3.12/test_app.txt@@@0"
        "12@@@Custom container name@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -k -n build4-test-custom echo 'test' && sleep 1 && docker ps -a --filter 'name=build4-test-custom' --format '{{.Names}}' | grep -q build4-test-custom && docker rm -f build4-test-custom@@@0"
        "13@@@Keep container option@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -k -n build4-test-keep echo 'test' && sleep 1 && docker ps -a --filter 'name=build4-test-keep' --format '{{.Names}}' | grep -q build4-test-keep && docker rm -f build4-test-keep@@@0"
        "14@@@Build with install target and copy from subdirectory@@@cd $TEST_DIR && printf '#!/bin/sh\napk update && apk add --no-cache make\n' > setup_alpine_test4.sh && chmod +x setup_alpine_test4.sh && $BUILD4_SCRIPT -t alpine:3.12 -p setup_alpine_test4.sh -i bin/test_app.txt make install && test -f build4/alpine-3.12/test_app.txt@@@0"
        "15@@@Non-existent pre-script error@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -p nonexistent.sh echo test@@@1"
        "16@@@OS name extraction for default outdir@@@cd $TEST_DIR && rm -rf build4 && $BUILD4_SCRIPT -t alpine:3.12 -i test_app.txt -- sh -c 'echo test > test_app.txt' && test -d build4/alpine-3.12@@@0"
        "17@@@Copy directory@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -i bin -- sh -c 'mkdir -p bin && echo test > bin/file.txt' && test -d build4/alpine-3.12/bin && test -f build4/alpine-3.12/bin/file.txt@@@0"
        "18@@@Build command with multiple arguments@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -i multiargs.txt -- sh -c 'echo arg1 arg2 arg3 > multiargs.txt' && test -f build4/alpine-3.12/multiargs.txt@@@0"
        "19@@@Warning for non-existent image file@@@cd $TEST_DIR && $BUILD4_SCRIPT -t alpine:3.12 -i nonexistent.txt echo test 2>&1 | grep -q 'Warning: File not found'@@@0"
        "20@@@Long option names@@@cd $TEST_DIR && $BUILD4_SCRIPT --target alpine:3.12 --outdir $TEST_OUTPUT_DIR --image test_app.txt -- sh -c 'echo test > test_app.txt' && test -f $TEST_OUTPUT_DIR/test_app.txt@@@0"
    )
}

# Parse test definition and set variables
parse_test_def() {
    local test_def="$1"
    # Split from the beginning: num@@@name@@@cmd@@@expected
    local num="${test_def%%@@@*}"
    local rest="${test_def#*@@@}"
    local name="${rest%%@@@*}"
    local rest2="${rest#*@@@}"
    # For the last split, reverse the string, split, then reverse back
    local rest2_rev=$(echo "$rest2" | rev)
    local expected_rev="${rest2_rev%%@@@*}"
    local expected=$(echo "$expected_rev" | rev)
    local cmd_len=$((${#rest2} - ${#expected} - 3))
    local cmd="${rest2:0:$cmd_len}"
    # Return values via global variables (bash doesn't support returning multiple values)
    PARSE_NUM="$num"
    PARSE_NAME="$name"
    PARSE_CMD="$cmd"
    PARSE_EXPECTED="$expected"
}

# Run a specific test by number
run_test_by_number() {
    local test_num="$1"
    local found=false
    
    for test_def in "${TEST_DEFS[@]}"; do
        parse_test_def "$test_def"
        if [ "$PARSE_NUM" = "$test_num" ]; then
            found=true
            run_test "$PARSE_NUM" "$PARSE_NAME" "$PARSE_CMD" "$PARSE_EXPECTED"
            break
        fi
    done
    
    if [ "$found" = false ]; then
        echo -e "${RED}Error: Test number $test_num not found${NC}" >&2
        exit 1
    fi
}

# Run all tests
run_all_tests() {
    for test_def in "${TEST_DEFS[@]}"; do
        parse_test_def "$test_def"
        run_test "$PARSE_NUM" "$PARSE_NAME" "$PARSE_CMD" "$PARSE_EXPECTED"
    done
}

# Retry failed tests
retry_failed_tests() {
    if [ ${#FAILED_TEST_NUMS[@]} -eq 0 ]; then
        return 0
    fi
    
    echo ""
    echo -e "${YELLOW}=== Retrying Failed Tests ===${NC}"
    
    local retry_passed=0
    local still_failed=()
    
    for test_num in "${FAILED_TEST_NUMS[@]}"; do
        for test_def in "${TEST_DEFS[@]}"; do
            parse_test_def "$test_def"
            if [ "$PARSE_NUM" = "$test_num" ]; then
                echo ""
                echo -e "${YELLOW}Retrying Test $test_num: $PARSE_NAME${NC}"
                # Temporarily reset counters for this retry
                local old_passed=$TESTS_PASSED
                local old_failed=$TESTS_FAILED
                TESTS_PASSED=0
                TESTS_FAILED=0
                
                if run_test "$PARSE_NUM" "$PARSE_NAME" "$PARSE_CMD" "$PARSE_EXPECTED"; then
                    retry_passed=$((retry_passed + 1))
                    TESTS_PASSED=$((old_passed + 1))
                    TESTS_FAILED=$((old_failed - 1))
                else
                    still_failed+=("$test_num")
                    TESTS_PASSED=$old_passed
                    TESTS_FAILED=$old_failed
                fi
                break
            fi
        done
    done
    
    FAILED_TEST_NUMS=("${still_failed[@]}")
    
    echo ""
    echo -e "${YELLOW}Retry Summary:${NC}"
    echo -e "  Passed on retry: $retry_passed"
    echo -e "  Still failed: ${#still_failed[@]}"
}

# Check if Docker is available
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Error: Docker is not installed or not in PATH${NC}"
    exit 1
fi

# Check if Docker daemon is running
if ! docker info &> /dev/null; then
    echo -e "${RED}Error: Docker daemon is not running${NC}"
    exit 1
fi

echo -e "${GREEN}=== Running build4 Tests ===${NC}\n"

setup_test_env
define_tests

# Reset counters for specific test run
if [ -n "$TEST_NUMBER" ]; then
    TESTS_PASSED=0
    TESTS_FAILED=0
    TOTAL_TESTS=0
    FAILED_TEST_NUMS=()
    run_test_by_number "$TEST_NUMBER"
else
    run_all_tests
    
    # Automatically retry failed tests
    if [ ${#FAILED_TEST_NUMS[@]} -gt 0 ]; then
        retry_failed_tests
    fi
fi

# Print summary
echo ""
echo -e "${GREEN}=== Test Summary ===${NC}"
echo -e "Total tests: $TOTAL_TESTS"
echo -e "${GREEN}Passed: $TESTS_PASSED${NC}"
if [ $TESTS_FAILED -gt 0 ]; then
    echo -e "${RED}Failed: $TESTS_FAILED${NC}"
    if [ ${#FAILED_TEST_NUMS[@]} -gt 0 ]; then
        echo -e "${RED}Failed test numbers: ${FAILED_TEST_NUMS[*]}${NC}"
    fi
    exit 1
else
    echo -e "${GREEN}Failed: $TESTS_FAILED${NC}"
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
fi
