package cmd

import (
	"fmt"

	"github.com/keithagy/clyde/internal/database"
	"github.com/keithagy/clyde/internal/models"
	"github.com/spf13/cobra"
)

var laterCmd = &cobra.Command{
	Use:   "later [todo text]",
	Short: "Add a todo to the back of the queue",
	Long:  `Add a new todo item to the back of the deque. This todo will be processed after existing items.`,
	Args:  cobra.ExactArgs(1),
	Example: `  clyde later "fix up gateway return types"
  clyde later "refactor user service"`,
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

		// Add to back
		deque.PushBack(todo)

		// Save updated deque
		if err := db.SaveDeque(deque); err != nil {
			return fmt.Errorf("failed to save todos: %w", err)
		}

		fmt.Printf("Added to back: %s\n", todoText)
		return nil
	},
}
