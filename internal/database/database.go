package database

import (
	"database/sql"
	"fmt"
	"os"
	"path/filepath"
	"time"

	"github.com/keithagy/clyde/internal/models"
	_ "modernc.org/sqlite"
)

type DB struct {
	conn *sql.DB
}

// TodoDeque represents an in-memory deque of todos
type TodoDeque struct {
	items []*models.Todo
}

// NewDB creates a new database connection and initializes tables
func NewDB() (*DB, error) {
	dbPath, err := getDBPath()
	if err != nil {
		return nil, fmt.Errorf("failed to get database path: %w", err)
	}

	// Ensure directory exists
	if err := os.MkdirAll(filepath.Dir(dbPath), 0755); err != nil {
		return nil, fmt.Errorf("failed to create clyde directory: %w", err)
	}

	conn, err := sql.Open("sqlite", dbPath)
	if err != nil {
		return nil, fmt.Errorf("failed to open database: %w", err)
	}

	db := &DB{conn: conn}
	if err := db.init(); err != nil {
		return nil, fmt.Errorf("failed to initialize database: %w", err)
	}

	return db, nil
}

// Close closes the database connection
func (db *DB) Close() error {
	return db.conn.Close()
}

// init creates the necessary tables
func (db *DB) init() error {
	todosTable := `
	CREATE TABLE IF NOT EXISTS todos (
		id TEXT PRIMARY KEY,
		text TEXT NOT NULL,
		created_at DATETIME NOT NULL,
		order_index INTEGER NOT NULL
	);`

	completedTable := `
	CREATE TABLE IF NOT EXISTS completed (
		id TEXT PRIMARY KEY,
		text TEXT NOT NULL,
		created_at DATETIME NOT NULL,
		completed_at DATETIME NOT NULL
	);`

	if _, err := db.conn.Exec(todosTable); err != nil {
		return fmt.Errorf("failed to create todos table: %w", err)
	}

	if _, err := db.conn.Exec(completedTable); err != nil {
		return fmt.Errorf("failed to create completed table: %w", err)
	}

	return nil
}

// LoadDeque loads all todos from database into a deque ordered by order_index
func (db *DB) LoadDeque() (*TodoDeque, error) {
	query := `SELECT id, text, created_at FROM todos ORDER BY order_index`
	rows, err := db.conn.Query(query)
	if err != nil {
		return nil, fmt.Errorf("failed to load todos: %w", err)
	}
	defer rows.Close()

	var items []*models.Todo
	for rows.Next() {
		var todo models.Todo
		var createdAtStr string

		if err := rows.Scan(&todo.ID, &todo.Text, &createdAtStr); err != nil {
			return nil, fmt.Errorf("failed to scan todo: %w", err)
		}

		todo.CreatedAt, err = time.Parse(time.RFC3339Nano, createdAtStr)
		if err != nil {
			return nil, fmt.Errorf("failed to parse created_at: %w", err)
		}

		items = append(items, &todo)
	}

	return &TodoDeque{items: items}, nil
}

// SaveDeque saves the entire deque state to database
func (db *DB) SaveDeque(deque *TodoDeque) error {
	tx, err := db.conn.Begin()
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer tx.Rollback()

	// Clear existing todos
	if _, err := tx.Exec("DELETE FROM todos"); err != nil {
		return fmt.Errorf("failed to clear todos: %w", err)
	}

	// Insert todos with order indices
	stmt, err := tx.Prepare("INSERT INTO todos (id, text, created_at, order_index) VALUES (?, ?, ?, ?)")
	if err != nil {
		return fmt.Errorf("failed to prepare insert statement: %w", err)
	}
	defer stmt.Close()

	for i, todo := range deque.items {
		createdAtStr := todo.CreatedAt.Format(time.RFC3339Nano)
		if _, err := stmt.Exec(todo.ID, todo.Text, createdAtStr, i); err != nil {
			return fmt.Errorf("failed to insert todo: %w", err)
		}
	}

	return tx.Commit()
}

// CompleteTodo moves a todo from active to completed
func (db *DB) CompleteTodo(todo *models.Todo) error {
	completed := todo.Complete()

	tx, err := db.conn.Begin()
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer tx.Rollback()

	// Insert into completed
	completedAtStr := completed.CompletedAt.Format(time.RFC3339Nano)
	createdAtStr := completed.CreatedAt.Format(time.RFC3339Nano)

	_, err = tx.Exec(
		"INSERT INTO completed (id, text, created_at, completed_at) VALUES (?, ?, ?, ?)",
		completed.ID, completed.Text, createdAtStr, completedAtStr,
	)
	if err != nil {
		return fmt.Errorf("failed to insert completed todo: %w", err)
	}

	// Remove from todos
	_, err = tx.Exec("DELETE FROM todos WHERE id = ?", todo.ID)
	if err != nil {
		return fmt.Errorf("failed to delete todo: %w", err)
	}

	return tx.Commit()
}

// GetCompletedCount returns the number of completed todos
func (db *DB) GetCompletedCount() (int, error) {
	var count int
	err := db.conn.QueryRow("SELECT COUNT(*) FROM completed").Scan(&count)
	if err != nil {
		return 0, fmt.Errorf("failed to count completed todos: %w", err)
	}
	return count, nil
}

// ClearAll removes all todos and completed items from the database
func (db *DB) ClearAll() error {
	tx, err := db.conn.Begin()
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer tx.Rollback()

	// Clear todos table
	if _, err := tx.Exec("DELETE FROM todos"); err != nil {
		return fmt.Errorf("failed to clear todos: %w", err)
	}

	// Clear completed table
	if _, err := tx.Exec("DELETE FROM completed"); err != nil {
		return fmt.Errorf("failed to clear completed: %w", err)
	}

	return tx.Commit()
}

// Deque operations

// PushFront adds a todo to the front of the deque
func (d *TodoDeque) PushFront(todo *models.Todo) {
	d.items = append([]*models.Todo{todo}, d.items...)
}

// PushBack adds a todo to the back of the deque
func (d *TodoDeque) PushBack(todo *models.Todo) {
	d.items = append(d.items, todo)
}

// Remove removes a todo by ID and returns it
func (d *TodoDeque) Remove(id string) *models.Todo {
	for i, todo := range d.items {
		if todo.ID == id {
			// Remove from slice
			d.items = append(d.items[:i], d.items[i+1:]...)
			return todo
		}
	}
	return nil
}

// Items returns all todos in deque order
func (d *TodoDeque) Items() []*models.Todo {
	return d.items
}

// IsEmpty returns true if deque is empty
func (d *TodoDeque) IsEmpty() bool {
	return len(d.items) == 0
}

// getDBPath returns the path to the SQLite database file
func getDBPath() (string, error) {
	homeDir, err := os.UserHomeDir()
	if err != nil {
		return "", err
	}
	return filepath.Join(homeDir, ".clyde", "clyde.db"), nil
}
