# Clyde 🚀

A minimalist CLI todo manager that organizes tasks in a deque structure. Simple, fast, and focused on getting things done.

## Features

- **Deque-based organization**: Add urgent tasks to the front (`next`) or regular tasks to the back (`later`)
- **Fuzzy-finding TUI**: Interactive interface for marking todos as complete
- **Persistent storage**: SQLite database keeps your todos safe
- **Zero configuration**: Works out of the box
- **Cross-platform**: Pure Go implementation

## Installation

### For Users

```bash
git clone <repository-url>
cd clyde
go build -o clyde .
mv clyde /usr/local/bin/  # or any directory in your PATH
```

### For Developers

```bash
git clone <repository-url>
cd clyde
make check-env      # Verify prerequisites (Go, Docker)
make dev-safe       # Safe containerized build and test
```

See [DEVELOPMENT.md](DEVELOPMENT.md) for detailed development setup.

## Usage

### Add todos

```bash
# Add urgent task to front of queue
clyde next "fix production bug"

# Add regular task to back of queue
clyde later "refactor user service"
```

### Clear all todos (DANGEROUS)

```bash
# Interactive confirmation required
clyde clear

# Skip confirmation (use with extreme caution)
clyde clear --force
```

### View current todos

```bash
clyde show
```

Output:

```
Current todos (3):

1. fix production bug
2. take care of alerting task
3. refactor user service
```

### Mark todos as done

```bash
clyde done
```

This opens an interactive fuzzy-finding interface where you can:

- Use arrow keys to navigate
- Type `/` to filter/search todos
- Press `Enter` to mark selected todo as complete
- Press `Esc` or `q` to cancel

### Clear everything

```bash
clyde clear
```

**⚠️ WARNING**: This permanently deletes ALL todos and completed items!

The command requires double confirmation:

1. Type `yes` when asked if you're sure
2. Type `DELETE` to confirm the destructive operation

Use `--force` flag to skip confirmation (not recommended).

### Get help

```bash
clyde --help
clyde [command] --help
```

## How it works

Clyde manages todos as a **deque** (double-ended queue):

- `clyde next` → pushes to **front** (for urgent tasks)
- `clyde later` → pushes to **back** (for regular tasks)
- `clyde show` → displays from **front to back**
- `clyde done` → removes completed items from anywhere in the queue

This gives you both **stack** semantics (do urgent things first) and **queue** semantics (do regular things in order).

## Data storage

Todos are stored in `~/.clyde/clyde.db` (SQLite database). Completed todos are kept with timestamps for potential future features.

## Architecture

- **CLI**: Cobra framework for command structure
- **TUI**: Bubbletea for interactive todo completion
- **Storage**: SQLite with pure Go driver (no CGO required)
- **Structure**: In-memory deque operations with database snapshots

## Testing

Clyde includes comprehensive testing with **containerized isolation** to protect your personal data:

### Containerized Testing (Recommended)

```bash
make test-quick     # Fast validation (containerized)
make test          # Full test suite (containerized)
make test-manual   # Interactive testing environment
```

### Direct Testing (Advanced)

```bash
./test.sh         # 31+ comprehensive tests
./quick-test.sh   # Fast development validation
```

**Test Coverage:**

- All core commands (next, later, show, done, clear)
- Deque ordering and persistence
- Error handling and edge cases
- Database operations and cleanup
- Command line argument validation
- Stress testing with 100+ todos
- Unicode and special character support

**Safe Testing**: Containerized tests never touch your personal `~/.clyde/` data!

## Development

Clyde provides a safe, containerized development environment that protects your personal todo data:

```bash
make help           # See all available commands
make dev-safe       # Safe development cycle
make test-shell     # Interactive development environment
```

Key development features:

- **Docker isolation** - Your personal `~/.clyde/` data is never touched
- **Comprehensive testing** - 31+ automated test cases
- **Cross-platform builds** - Linux, macOS, Windows
- **Makefile automation** - Streamlined development workflow

See [DEVELOPMENT.md](DEVELOPMENT.md) for detailed contributor guide.

## Roadmap

- [x] Clear all todos (destructive operation with confirmation)
- [x] Comprehensive test suite with automated validation
- [x] Containerized development environment
- [x] Safe testing that protects personal data
- [ ] Undo completed todos
- [ ] Delete/forget old completed todos
- [ ] Export todos to different formats
- [ ] Basic analytics (completion rates, etc.)

---

**Philosophy**: Clyde embraces simplicity. No complex project hierarchies, no overwhelming feature sets, just a clean deque of things to do. Perfect for developers who want to stay focused.
