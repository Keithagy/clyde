package cmd

import (
	"fmt"

	"github.com/keithagy/clyde/internal/database"
	"github.com/keithagy/clyde/internal/tui"
	"github.com/spf13/cobra"
)

var doneCmd = &cobra.Command{
	Use:     "done",
	Short:   "Mark a todo as completed",
	Long:    `Open a fuzzy-finding interface to select and mark a todo as completed.`,
	Example: `  clyde done`,
	RunE: func(cmd *cobra.Command, args []string) error {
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

		// Check if empty
		if deque.IsEmpty() {
			fmt.Println("No todos to mark as done. Add some with 'clyde next' or 'clyde later'!")
			return nil
		}

		// Run TUI to select todo
		selectedTodo, err := tui.RunDoneUI(deque.Items())
		if err != nil {
			return fmt.Errorf("failed to run selection interface: %w", err)
		}

		// If user cancelled selection
		if selectedTodo == nil {
			fmt.Println("Cancelled.")
			return nil
		}

		// Mark todo as completed in database
		if err := db.CompleteTodo(selectedTodo); err != nil {
			return fmt.Errorf("failed to complete todo: %w", err)
		}

		// Remove from deque and save updated state
		deque.Remove(selectedTodo.ID)
		if err := db.SaveDeque(deque); err != nil {
			return fmt.Errorf("failed to save updated todos: %w", err)
		}

		fmt.Printf("Completed: %s\n", selectedTodo.Text)
		return nil
	},
}
