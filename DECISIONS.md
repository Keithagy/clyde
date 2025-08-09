# Clyde - Design Decisions Log

## Core Architecture Decisions

**Data Model:**

- Todo items contain: text description + creation timestamp
- Completed todos contain: text description + creation timestamp + completion timestamp
- Simple deque semantics: `next` pushes to front, `later` pushes to back

**Persistence:**

- SQLite database for storage (pure Go driver: modernc.org/sqlite)
- Database location: `~/.clyde/clyde.db`
- Tables: `todos` (current deque snapshot) and `completed` (done items)
- In-memory deque management: load on startup, persist after every operation
- Todo identification: creation_timestamp + hash(text)[0:8]

**CLI Framework:**

- Cobra for command structure and argument parsing

**TUI Implementation:**

- Bubbletea for `clyde done` fuzzy-finding interface
- Only show current (incomplete) todos in the fuzzy finder

**Display Behavior:**

- `clyde show` displays todos in deque order (front to back)
- No visual distinction between "next" vs "later" items - both are just ordered

**Implementation Details:**

- No position field needed - database stores exact deque order
- Each command loads todos, performs operation, saves entire state
- Simple schema: id (timestamp+hash), text, created_at

**Future Features (deferred):**

- Ability to forget/delete completed items
- Ability to undo completions

## Implementation Status

✅ **COMPLETED** - Initial implementation finished and tested

**What's Working:**

- All core commands implemented: `next`, `later`, `show`, `done`, `clear`
- SQLite database persistence with proper schema
- In-memory deque operations with database snapshots
- Bubbletea TUI for todo completion selection
- Proper deque ordering (front to back display)
- Cross-platform Go binary compilation

**Project Structure:**

```
clyde/
├── cmd/                 # Cobra command implementations
│   ├── root.go         # Main command setup
│   ├── next.go         # Add todo to front
│   ├── later.go        # Add todo to back
│   ├── done.go         # Mark todo complete (with TUI)
│   └── show.go         # Display current todos
├── internal/
│   ├── database/       # SQLite operations & deque management
│   ├── models/         # Todo data structures
│   └── tui/           # Bubbletea completion interface
├── main.go            # Application entry point
└── DECISIONS.md       # This file
```

**Testing Completed:**

- Adding todos to front/back of deque
- Proper ordering maintained across operations
- Database persistence across command invocations
- TUI interface launches correctly for todo completion

**Ready for use!** 🎉

## Additional Features Added

**Clear Command (Destructive Operation):**

- `clyde clear` - Interactive confirmation to wipe all state
- `clyde clear --force` - Skip confirmation (dangerous)
- Double confirmation required: "yes" + "DELETE"
- Shows counts of items to be deleted before confirmation
- Clears both active todos and completed history
- Safer than sudo requirement (operates on user's data only)

## Testing Implementation

**Comprehensive Test Suite:**

- `test.sh` - Full automated test suite with 31+ test cases
- `quick-test.sh` - Fast development validation script
- Test coverage includes:
  - Core commands (next, later, show, done, clear)
  - Deque ordering and persistence
  - Error handling and edge cases
  - Database operations and cleanup
  - Command line argument validation
  - Stress testing with 100+ todos
  - Unicode and special character support
  - Interactive confirmation flows
  - Empty state handling

**Testing Strategy:**

- Automated test scripts capture all manual testing scenarios
- Color-coded test output for easy identification of issues
- Cleanup functions ensure tests don't interfere with each other
- Both success and failure paths tested
- Database state validation after operations
- Cross-platform compatibility (pure Go, no CGO)

**Test Results:**

- All 31 test cases passing ✅
- Stress tested with 100+ todos
- Edge cases handled properly
- Ready for production use

## Containerized Testing Implementation

**Safe Development Environment:**

- Docker-based testing environment that isolates all testing from personal data
- `Dockerfile` creates lightweight Alpine container with Go build environment
- `Makefile` provides comprehensive automation for development workflow
- Personal `~/.clyde/` data is never touched during containerized testing

**Makefile Automation:**

- `make test` - Full test suite in isolated container
- `make test-quick` - Fast validation in container
- `make test-shell` - Interactive development shell
- `make test-manual` - Manual testing environment
- `make dev-safe` - Safe development cycle
- `make backup-data` / `make restore-data` - Personal data protection

**Safety Features:**

- Container environment detection in test scripts
- Automatic cleanup of test data after each run
- Clear warnings when running local tests that might affect personal data
- Backup/restore functionality for local development
- `.dockerignore` optimization for fast container builds

**Development Benefits:**

- Zero risk to personal todo data during development
- Consistent testing environment across different machines
- Fast iteration with cached Docker layers
- Cross-platform compatibility testing
- Comprehensive automation reducing manual errors

**Files Added:**

- `Dockerfile` - Testing container definition
- `Makefile` - Development workflow automation
- `DEVELOPMENT.md` - Comprehensive developer guide
- `.dockerignore` - Container build optimization
