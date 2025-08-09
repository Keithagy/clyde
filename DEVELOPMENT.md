# Clyde Development Guide

Welcome to Clyde development! This guide will help you get set up and contribute to the project safely.

## 🚀 Quick Start

```bash
# Clone and setup
git clone <repository-url>
cd clyde
make check-env      # Verify prerequisites
make dev-safe       # Safe containerized build and test
```

## 📋 Prerequisites

- **Go 1.24.5+**: Programming language
- **Docker**: For isolated testing (protects your personal Clyde data)
- **Make**: Build automation (usually pre-installed)

Verify your setup:
```bash
make check-env
```

## 🏗️ Project Structure

```
clyde/
├── cmd/                    # CLI command implementations
│   ├── root.go            # Main cobra setup
│   ├── next.go            # Add todo to front
│   ├── later.go           # Add todo to back
│   ├── done.go            # Complete todos (with TUI)
│   ├── show.go            # Display todos
│   └── clear.go           # Clear all data
├── internal/
│   ├── database/          # SQLite operations & deque management
│   ├── models/            # Data structures (Todo, CompletedTodo)
│   └── tui/              # Bubbletea UI components
├── test.sh               # Comprehensive test suite
├── quick-test.sh         # Fast development tests
├── Makefile             # Build automation
├── Dockerfile           # Testing container
└── main.go              # Application entry point
```

## 🔧 Development Workflow

### Safe Development (Recommended)

Uses Docker to isolate testing from your personal Clyde data:

```bash
# Quick development cycle
make dev-safe               # Build + quick test (containerized)

# Comprehensive testing
make test                   # Full test suite (containerized)

# Interactive development
make test-shell             # Get shell in test container
make test-manual            # Manual testing environment
```

### Local Development (Advanced)

⚠️ **WARNING**: This can interfere with your personal `~/.clyde/` data!

```bash
# Quick cycle (modifies your data)
make dev                    # Build + quick test locally

# Safe local testing (backs up your data)
make dev-test               # Temporary backup/restore
```

### Manual Testing Commands

In the test container or locally:

```bash
# Basic workflow
./clyde next "urgent task"
./clyde later "regular task"
./clyde show
./clyde done                # Interactive TUI
./clyde clear --force       # Clear everything
```

## 🧪 Testing

### Test Suites

1. **Quick Test** (`make test-quick`):
   - Core functionality validation
   - ~10 seconds
   - Perfect for development iterations

2. **Comprehensive Test** (`make test`):
   - 31+ test cases
   - Edge cases, stress testing
   - ~30 seconds

3. **Manual Testing** (`make test-manual`):
   - Interactive environment
   - Test TUI components
   - Verify user experience

### Test Coverage

Our tests validate:
- ✅ Core commands (next, later, show, done, clear)
- ✅ Deque ordering and persistence
- ✅ Database operations
- ✅ Error handling and edge cases
- ✅ Interactive confirmation flows
- ✅ Unicode and special characters
- ✅ Stress testing (100+ todos)

### Adding Tests

Add test cases in `test.sh`:

```bash
test_new_feature() {
    run_test "New feature description"

    # Setup
    cleanup_db

    # Test logic
    local output
    output=$($CLYDE_BIN new-command "test data")

    # Assertions
    if echo "$output" | grep -q "expected result"; then
        log_success "New feature works correctly"
    else
        log_error "New feature failed: $output"
    fi
}
```

## 🏭 Building and Installation

### Development Builds

```bash
make build                  # Local binary
make docker-build          # Container image
```

### Release Builds

```bash
make build-release          # Multi-platform binaries in dist/
```

### Installation

```bash
make install                # Install to /usr/local/bin/
make uninstall              # Remove from system
```

## 🗄️ Database Architecture

Clyde uses SQLite with a simple schema:

### Tables

**todos** (active queue):
```sql
id TEXT PRIMARY KEY         -- timestamp_hash
text TEXT NOT NULL          -- todo description
created_at DATETIME         -- creation timestamp
order_index INTEGER         -- deque position (0=front)
```

**completed** (done items):
```sql
id TEXT PRIMARY KEY         -- same as todos.id
text TEXT NOT NULL          -- todo description
created_at DATETIME         -- original creation
completed_at DATETIME       -- completion timestamp
```

### Deque Operations

- **Load**: Read all todos ordered by `order_index`
- **Save**: Clear table, re-insert with new order indices
- **Complete**: Move from `todos` to `completed` table

## 🔄 Making Changes

### 1. Setup Development Environment

```bash
git clone <repo>
cd clyde
make check-env
make dev-safe               # Verify everything works
```

### 2. Make Changes

- Edit source files in `cmd/`, `internal/`, etc.
- Follow Go conventions and existing patterns
- Add tests for new functionality

### 3. Test Changes

```bash
make test-quick             # Fast validation
make test                   # Comprehensive testing
make lint                   # Code quality (if available)
```

### 4. Manual Testing

```bash
make test-manual            # Interactive testing
# Try various scenarios, edge cases
```

### 5. Submit Changes

```bash
git add .
git commit -m "feat: describe your changes"
git push origin feature-branch
# Create pull request
```

## 🛠️ Common Development Tasks

### Adding a New Command

1. Create `cmd/newcommand.go`:
```go
package cmd

import (
    "github.com/spf13/cobra"
    "github.com/clyde/clyde/internal/database"
)

var newCommandCmd = &cobra.Command{
    Use:   "newcommand",
    Short: "Description",
    RunE: func(cmd *cobra.Command, args []string) error {
        // Implementation
        return nil
    },
}
```

2. Register in `cmd/root.go`:
```go
rootCmd.AddCommand(newCommandCmd)
```

3. Add tests in `test.sh`
4. Test with `make test-quick`

### Modifying Database Schema

1. Update `internal/database/database.go`
2. Consider migration strategy for existing users
3. Update tests to match new schema
4. Test thoroughly with `make test`

### Adding TUI Components

1. Create components in `internal/tui/`
2. Follow Bubbletea patterns from `done.go`
3. Test interactively with `make test-manual`

## 🚨 Troubleshooting

### Container Issues

```bash
# Clean and rebuild
make docker-clean
make docker-build

# Check container logs
docker logs clyde-test-container
```

### Build Issues

```bash
# Clean and retry
make clean
make build

# Check dependencies
go mod verify
go mod tidy
```

### Test Failures

```bash
# Run specific test sections
./test.sh 2>&1 | grep -A 5 -B 5 "FAIL"

# Debug in container
make test-shell
./test.sh
```

### Personal Data Conflicts

If you accidentally modify your personal Clyde data:

```bash
# Backup before development
make backup-data

# Restore if needed
make restore-data
```

## 📚 Resources

- **Go Documentation**: https://golang.org/doc/
- **Cobra CLI**: https://github.com/spf13/cobra
- **Bubbletea TUI**: https://github.com/charmbracelet/bubbletea
- **SQLite**: https://www.sqlite.org/docs.html

## 🤝 Contributing Guidelines

1. **Safety First**: Always use containerized testing (`make dev-safe`)
2. **Test Everything**: Add tests for new features
3. **Keep It Simple**: Follow Clyde's minimalist philosophy
4. **Document Changes**: Update relevant documentation
5. **Respect Data**: Never break existing user data

---

**Happy Coding!** 🎉

Remember: The goal is to keep Clyde simple, reliable, and focused on the core deque-based todo management experience.
