package cmd

import (
	"fmt"

	"github.com/keithagy/clyde/internal/database"
	"github.com/keithagy/clyde/internal/models"
	"github.com/spf13/cobra"
)

var nextCmd = &cobra.Command{
	Use:   "next [todo text]",
	Short: "Add a todo to the front of the queue",
	Long:  `Add a new todo item to the front of the deque. This todo will be processed before existing items.`,
	Args:  cobra.ExactArgs(1),
	Example: `  clyde next "take care of alerting task"
  clyde next "urgent: fix production bug"`,
	RunE: func(cmd *cobra.Command, args []string) error {
		todoText := args[0]

		// Create new todo
		todo := models.NewTodo(todoText)

		// Open database
		db, err := database.NewDB()
		if err != nil {
			return fmt.Errorf("failed to open database: %w", err)
		}
		defer db.Close()

		// Load current deque
		deque, err := db.LoadDeque()
		if err != nil {
			return fmt.Errorf("failed to load todos: %w", err)
		}

		// Add to front
		deque.PushFront(todo)

		// Save updated deque
		if err := db.SaveDeque(deque); err != nil {
			return fmt.Errorf("failed to save todos: %w", err)
		}

		fmt.Printf("Added to front: %s\n", todoText)
		return nil
	},
}
