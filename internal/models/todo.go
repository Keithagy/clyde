package models

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"time"
)

// Todo represents an active todo item in the deque
type Todo struct {
	ID        string    `json:"id"`
	Text      string    `json:"text"`
	CreatedAt time.Time `json:"created_at"`
}

// CompletedTodo represents a completed todo item
type CompletedTodo struct {
	ID          string    `json:"id"`
	Text        string    `json:"text"`
	CreatedAt   time.Time `json:"created_at"`
	CompletedAt time.Time `json:"completed_at"`
}

// NewTodo creates a new Todo with generated ID
func NewTodo(text string) *Todo {
	createdAt := time.Now()
	id := generateID(text, createdAt)

	return &Todo{
		ID:        id,
		Text:      text,
		CreatedAt: createdAt,
	}
}

// Complete converts a Todo to a CompletedTodo
func (t *Todo) Complete() *CompletedTodo {
	return &CompletedTodo{
		ID:          t.ID,
		Text:        t.Text,
		CreatedAt:   t.CreatedAt,
		CompletedAt: time.Now(),
	}
}

// generateID creates a unique ID from timestamp and text hash
func generateID(text string, createdAt time.Time) string {
	// Create hash of the text
	hasher := sha256.New()
	hasher.Write([]byte(text))
	hash := hasher.Sum(nil)

	// Take first 8 bytes of hash
	hashHex := hex.EncodeToString(hash[:8])

	// Combine timestamp (unix nano) with hash
	timestamp := createdAt.UnixNano()
	return fmt.Sprintf("%d_%s", timestamp, hashHex)
}
