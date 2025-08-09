#!/bin/bash

# Clyde Testing Script
# Comprehensive test suite for the Clyde todo manager
# Supports both local and containerized environments

# Don't exit on errors - we need to test error conditions
set +e



# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Binary path
CLYDE_BIN="./clyde"

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((TESTS_PASSED++))
}

log_error() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((TESTS_FAILED++))
}

log_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

run_test() {
    ((TESTS_RUN++))
    local test_name="$1"
    log_info "Running: $test_name"
}

# Detect container environment (after functions are defined)
if [ -f /.dockerenv ] || [ -n "$CONTAINER" ]; then
    CONTAINER_ENV=true
    log_info "Running in containerized environment"
else
    CONTAINER_ENV=false
fi

cleanup_db() {
    if [ "$CONTAINER_ENV" = true ]; then
        log_info "Cleaning up database (container)..."
    else
        log_info "Cleaning up database (local)..."
    fi

    if [ -f ~/.clyde/clyde.db ]; then
        rm -f ~/.clyde/clyde.db
    fi
    if [ -d ~/.clyde ]; then
        rmdir ~/.clyde 2>/dev/null || rm -rf ~/.clyde 2>/dev/null || true
    fi

    # In container, also clean any temp files
    if [ "$CONTAINER_ENV" = true ]; then
        rm -f /tmp/clyde* 2>/dev/null || true
    fi
}

build_binary() {
    run_test "Building Clyde binary"

    # Skip building if binary already exists in container
    if [ "$CONTAINER_ENV" = true ] && [ -x "$CLYDE_BIN" ]; then
        log_success "Using pre-built binary from container"
    else
        go build -o clyde . 2>/dev/null
        local build_result=$?

        if [ $build_result -eq 0 ]; then
            log_success "Binary built successfully"
        else
            log_error "Failed to build binary"
            echo "Build failed. Please fix compilation errors before running tests."
            exit 1
        fi
    fi

    # Verify binary exists and is executable
    if [ -x "$CLYDE_BIN" ]; then
        log_success "Binary is executable"
    else
        log_error "Binary exists but is not executable"
        exit 1
    fi
}

test_help_command() {
    run_test "Help command"
    local output
    output=$($CLYDE_BIN --help)

    if echo "$output" | grep -q "Clyde is a minimalist todo manager"; then
        log_success "Help command shows correct description"
    else
        log_error "Help command missing or incorrect"
    fi

    if echo "$output" | grep -q "clear.*Clear all todos"; then
        log_success "Clear command appears in help"
    else
        log_error "Clear command missing from help"
    fi
}

test_empty_state() {
    run_test "Empty state handling"
    cleanup_db

    local output
    output=$($CLYDE_BIN show 2>&1)

    if echo "$output" | grep -q "No todos found"; then
        log_success "Empty state shows correct message"
    else
        log_error "Empty state message incorrect: $output"
    fi

    # Test done command with empty state
    output=$($CLYDE_BIN done 2>&1)
    if echo "$output" | grep -q "No todos to mark as done"; then
        log_success "Done command handles empty state correctly"
    else
        log_error "Done command empty state handling failed: $output"
    fi

    # Test clear command with empty state
    output=$($CLYDE_BIN clear --force 2>&1)
    if echo "$output" | grep -q "No todos or completed items to clear"; then
        log_success "Clear command handles empty state correctly"
    else
        log_error "Clear command empty state handling failed: $output"
    fi
}

test_adding_todos() {
    run_test "Adding todos (next and later)"
    cleanup_db

    # Add todos in specific order to test deque behavior
    $CLYDE_BIN next "urgent task 1"
    $CLYDE_BIN later "regular task 1"
    $CLYDE_BIN next "urgent task 2"
    $CLYDE_BIN later "regular task 2"

    local output
    output=$($CLYDE_BIN show)

    # Check order: newest urgent tasks first, then older urgent, then regular tasks in order
    if echo "$output" | grep -A 10 "Current todos" | grep -q "1. urgent task 2"; then
        log_success "Most recent 'next' task appears first"
    else
        log_error "Deque ordering incorrect for 'next' tasks"
    fi

    if echo "$output" | grep -A 10 "Current todos" | grep -q "4. regular task 2"; then
        log_success "Latest 'later' task appears at end"
    else
        log_error "Deque ordering incorrect for 'later' tasks"
    fi

    if echo "$output" | grep -q "Current todos (4)"; then
        log_success "Correct todo count displayed"
    else
        log_error "Todo count incorrect: $output"
    fi
}

test_show_command() {
    run_test "Show command formatting"

    local output
    output=$($CLYDE_BIN show)

    if echo "$output" | grep -q "Current todos ([0-9])"; then
        log_success "Show command displays count"
    else
        log_error "Show command count format incorrect"
    fi

    if echo "$output" | grep -q "^[0-9]\+\."; then
        log_success "Show command uses numbered list"
    else
        log_error "Show command numbering format incorrect"
    fi
}

test_clear_confirmation() {
    run_test "Clear command confirmation prompts"

    # Test cancellation with "no"
    local output
    output=$(printf "no\n" | $CLYDE_BIN clear 2>&1)

    if echo "$output" | grep -q "Operation cancelled"; then
        log_success "Clear command cancellation with 'no' works"
    else
        log_error "Clear command should cancel with 'no': $output"
    fi

    # Verify data still exists after cancellation
    local count_output
    count_output=$($CLYDE_BIN show)
    if echo "$count_output" | grep -q "Current todos ([0-9])"; then
        log_success "Data preserved after clear cancellation"
    else
        log_error "Data lost despite clear cancellation"
    fi

    # Test cancellation with wrong confirmation word
    output=$(printf "yes\nWRONG\n" | $CLYDE_BIN clear 2>&1)
    if echo "$output" | grep -q "Operation cancelled"; then
        log_success "Clear command cancellation with wrong confirmation works"
    else
        log_error "Clear command should cancel with wrong confirmation: $output"
    fi
}

test_clear_force() {
    run_test "Clear command with --force flag"

    # Add some test data
    $CLYDE_BIN next "test clear force"

    local output
    output=$($CLYDE_BIN clear --force 2>&1)

    if echo "$output" | grep -q "Successfully cleared"; then
        log_success "Clear --force completes successfully"
    else
        log_error "Clear --force failed: $output"
    fi

    # Verify data is actually cleared
    local verify_output
    verify_output=$($CLYDE_BIN show 2>&1)
    if echo "$verify_output" | grep -q "No todos found"; then
        log_success "Clear --force actually removes todos"
    else
        log_error "Clear --force didn't remove todos: $verify_output"
    fi
}

test_clear_interactive() {
    run_test "Clear command interactive confirmation"

    # Add test data
    $CLYDE_BIN next "test interactive clear"
    $CLYDE_BIN later "another test todo"

    local output
    output=$(printf "yes\nDELETE\n" | $CLYDE_BIN clear 2>&1)

    if echo "$output" | grep -q "Successfully cleared.*2 total items deleted"; then
        log_success "Interactive clear works with proper confirmation"
    else
        log_error "Interactive clear failed: $output"
    fi

    # Verify data is cleared
    local verify_output
    verify_output=$($CLYDE_BIN show 2>&1)
    if echo "$verify_output" | grep -q "No todos found"; then
        log_success "Interactive clear actually removes todos"
    else
        log_error "Interactive clear didn't remove todos: $verify_output"
    fi
}

test_persistence() {
    run_test "Data persistence across commands"
    cleanup_db

    # Add todos
    $CLYDE_BIN next "persistent task 1"
    $CLYDE_BIN later "persistent task 2"

    # Verify persistence by running show multiple times
    local output1 output2
    output1=$($CLYDE_BIN show)
    output2=$($CLYDE_BIN show)

    if [ "$output1" = "$output2" ]; then
        log_success "Data persists across multiple command invocations"
    else
        log_error "Data persistence failed"
    fi

    # Check database file was created
    if [ -f ~/.clyde/clyde.db ]; then
        log_success "Database file created successfully"
    else
        log_error "Database file not found"
    fi
}

test_database_location() {
    run_test "Database location and permissions"

    # Add a todo to ensure database is created
    $CLYDE_BIN next "test db location"

    if [ -f ~/.clyde/clyde.db ]; then
        log_success "Database created in correct location (~/.clyde/)"
    else
        log_error "Database not found in expected location"
    fi

    if [ -r ~/.clyde/clyde.db ] && [ -w ~/.clyde/clyde.db ]; then
        log_success "Database has correct permissions"
    else
        log_error "Database permissions incorrect"
    fi
}

test_command_line_args() {
    run_test "Command line argument handling"

    # Test commands with missing args
    local output

    # next command without argument should fail
    $CLYDE_BIN next 2>/dev/null
    if [ $? -ne 0 ]; then
        log_success "Next command properly requires argument"
    else
        log_error "Next command should require an argument"
    fi

    # later command without argument should fail
    $CLYDE_BIN later 2>/dev/null
    if [ $? -ne 0 ]; then
        log_success "Later command properly requires argument"
    else
        log_error "Later command should require an argument"
    fi

    # Test commands with arguments
    $CLYDE_BIN next "test arg handling" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        log_success "Next command accepts valid argument"
    else
        log_error "Next command should accept valid argument"
    fi
}

test_edge_cases() {
    run_test "Edge cases and error handling"
    cleanup_db

    # Test very long todo text
    local long_text
    long_text=$(printf 'a%.0s' {1..500})  # 500 character string

    $CLYDE_BIN next "$long_text" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        log_success "Handles very long todo text"
    else
        log_error "Should handle long todo text"
    fi

    # Test special characters
    $CLYDE_BIN next "Special chars: !@#\$%^&*()[]{}|;:,.<>?" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        log_success "Handles special characters in todo text"
    else
        log_error "Should handle special characters"
    fi

    # Test unicode
    $CLYDE_BIN next "Unicode: 你好 🚀 Здравствуй" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        log_success "Handles unicode characters"
    else
        log_error "Should handle unicode characters"
    fi
}

run_stress_test() {
    run_test "Stress test with many todos"
    cleanup_db

    log_info "Adding 100 todos..."
    for i in {1..50}; do
        $CLYDE_BIN next "urgent task $i" >/dev/null 2>&1
        $CLYDE_BIN later "regular task $i" >/dev/null 2>&1
    done

    local output
    output=$($CLYDE_BIN show)

    if echo "$output" | grep -q "Current todos (100)"; then
        log_success "Stress test: Handles 100 todos correctly"
    else
        log_error "Stress test failed: expected 100 todos"
    fi

    # Test clearing large dataset
    $CLYDE_BIN clear --force >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        log_success "Stress test: Can clear large dataset"
    else
        log_error "Stress test: Failed to clear large dataset"
    fi
}

print_summary() {
    echo
    echo "=============================="
    echo "         TEST SUMMARY"
    echo "=============================="
    echo "Tests Run:    $TESTS_RUN"
    echo "Tests Passed: $TESTS_PASSED"
    echo "Tests Failed: $TESTS_FAILED"
    echo

    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}All tests passed! ✅${NC}"
        return 0
    else
        echo -e "${RED}Some tests failed! ❌${NC}"
        return 1
    fi
}

main() {
    echo "=============================="
    echo "    CLYDE TESTING SUITE"
    if [ "$CONTAINER_ENV" = true ]; then
        echo "   (CONTAINERIZED ENVIRONMENT)"
    else
        echo "   (LOCAL ENVIRONMENT)"
    fi
    echo "=============================="
    echo

    # Build the binary first
    build_binary
    echo

    # Core functionality tests
    test_help_command
    test_empty_state
    test_adding_todos
    test_show_command
    test_persistence
    test_database_location
    test_command_line_args
    echo

    # Clear command tests
    test_clear_confirmation
    test_clear_force
    test_clear_interactive
    echo

    # Edge cases and stress tests
    test_edge_cases
    run_stress_test
    echo

    # Final cleanup
    cleanup_db

    if [ "$CONTAINER_ENV" = true ]; then
        log_info "Container testing completed - your personal data is safe!"
    fi

    print_summary
}

# Run the test suite
main "$@"
